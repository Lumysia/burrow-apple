#!/bin/bash
# Runs the package tests on this Mac, then the UI flow tests on a fresh iOS simulator.
#   scripts/test.sh [--no-ui]
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$root/scripts/burrow.sh"
swift test --package-path "$root/Packages/BurrowApp" --scratch-path "$build/spm-tests"
[ "${1:-}" = "--no-ui" ] && exit 0
simulator=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = [d for runtime, list in json.load(sys.stdin)["devices"].items() if "iOS" in runtime for d in list]
print(next(d["udid"] for d in devices if d["name"].startswith("iPhone")))')
xcrun simctl shutdown "$simulator" 2> /dev/null || true
xcrun simctl erase "$simulator"
trap 'xcrun simctl shutdown "$simulator" 2> /dev/null || true' EXIT
xcodebuild -project "$root/Burrow.xcodeproj" -scheme Burrow -destination "platform=iOS Simulator,id=$simulator" \
    -derivedDataPath "$build/dd-sim" -clonedSourcePackagesDirPath "$build/spm-clones" test -quiet
