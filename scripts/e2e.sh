#!/bin/bash
# Two Burrow devices and a friend on this Mac, with the app in a simulator as one of the devices: the `burrow` program at
# the pinned version is the person's keeper (another Burrow app) and a friend. The app links itself to the keeper,
# receives the friend's message and answers; the script checks the keeper lists the app's device and the friend got
# the answer.
#   scripts/e2e.sh
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$root/scripts/burrow.sh"
source_dir="$build/burrow/$pin"
(cd "$source_dir" && CARGO_TARGET_DIR="$build/cargo" cargo build --locked --release --bin burrow -q)
burrow="$build/cargo/release/burrow"
work=$(mktemp -d /tmp/burrow-e2e.XXXXXX)
exchange="$work/exchange"
mkdir -p "$exchange"
pids=()
cleanup() {
    for pid in "${pids[@]}"; do kill "$pid" 2> /dev/null || true; done
    [ -n "${simulator:-}" ] && xcrun simctl shutdown "$simulator" 2> /dev/null || true
    rm -rf "$work"
}
trap cleanup EXIT
wait_for() { for _ in $(seq 1 "$2"); do [ -e "$1" ] && return 0; sleep 1; done; echo "e2e: gave up waiting for $1" >&2; return 1; }
retry() { for _ in $(seq 1 30); do "$@" && return 0; sleep 2; done; return 1; }

"$burrow" init "$work/keeper" --label "Other app" > /dev/null
"$burrow" init "$work/friend" --label "Friend laptop" > /dev/null
"$burrow" run "$work/keeper" > "$work/keeper.log" 2>&1 & pids+=($!)
"$burrow" run "$work/friend" > "$work/friend.log" 2>&1 & pids+=($!)
retry "$burrow" profile "$work/keeper" --name "Test Person" > /dev/null
retry "$burrow" profile "$work/friend" --name "Test Friend" > /dev/null
invite=$("$burrow" invite "$work/keeper" | python3 -c 'import json,sys; print(json.load(sys.stdin)["invite"])')
person=$(python3 -c 'import sys; print(sys.argv[1].split("/")[3])' "$invite")
retry "$burrow" request "$work/friend" "$invite" > /dev/null
friend=
for _ in $(seq 1 60); do
    friend=$("$burrow" requests "$work/keeper" | python3 -c 'import json,sys; print(next((r["from"] for r in json.load(sys.stdin)["requests"]), ""))')
    [ -n "$friend" ] && break
    sleep 2
done
[ -n "$friend" ] || { echo "e2e: the friend's request never reached the keeper" >&2; exit 1; }
"$burrow" accept "$work/keeper" "$friend" > /dev/null

simulator=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = [d for runtime, list in json.load(sys.stdin)["devices"].items() if "iOS" in runtime for d in list]
print(next(d["udid"] for d in devices if d["name"].startswith("iPhone")))')
xcrun simctl shutdown "$simulator" 2> /dev/null || true
xcrun simctl erase "$simulator"
TEST_RUNNER_BURROW_E2E_DIR="$exchange" xcodebuild -project "$root/Burrow.xcodeproj" -scheme Burrow \
    -destination "platform=iOS Simulator,id=$simulator" -derivedDataPath "$build/dd-sim" \
    -clonedSourcePackagesDirPath "$build/spm-clones" -only-testing:BurrowFlowTests/LinkedDeviceTests test -quiet \
    > "$work/xcodebuild.log" 2>&1 & test_pid=$!

wait_for "$exchange/code" 600
"$burrow" device "$work/keeper" link "$(cat "$exchange/code")" > "$work/link.json"
wait_for "$exchange/linked" 180
named=
for _ in $(seq 1 60); do
    "$burrow" devices "$work/keeper" > "$work/devices.json"
    if grep -q '"Test Phone"' "$work/devices.json"; then named=1; break; fi
    sleep 2
done
echo "e2e: the keeper's device list: $(tr -d '\n' < "$work/devices.json" | cut -c1-600)"
[ -n "$named" ] || { echo "e2e: the keeper never saw the name typed on the new device" >&2; exit 1; }
retry "$burrow" send "$work/friend" "$person" Hello from a friend > /dev/null
wait_for "$exchange/sent" 300
answered=
for _ in $(seq 1 60); do
    if "$burrow" messages "$work/friend" "$person" | grep -q "Hello back from the app"; then answered=1; break; fi
    sleep 2
done
wait "$test_pid" || { tail -30 "$work/xcodebuild.log"; echo "e2e: the UI side failed" >&2; exit 1; }
python3 - "$work/devices.json" <<'PY'
import json, sys
text = open(sys.argv[1]).read()
print("e2e: keeper lists", [d.get("label") for d in json.loads(text).get("devices", json.loads(text)) if isinstance(d, dict)])
PY
[ -n "$answered" ] || { echo "e2e: the friend never got the answer" >&2; exit 1; }
echo "e2e: linked to the other app's identity, got the friend's message, the friend got the answer"
