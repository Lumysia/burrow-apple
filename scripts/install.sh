#!/bin/bash
# Builds a Release and installs it: the Mac app into /Applications, and the iOS app onto each device in DEVICES
# (UDIDs, from .local/settings.sh) that is connected now. Devices that are away are skipped and named.
#   scripts/install.sh [macos] [ios]
set -euo pipefail
source "$(dirname "$0")/env.sh"

state_of() {
    local listing
    listing=$(mktemp)
    xcrun devicectl list devices --json-output "$listing" > /dev/null
    python3 -c '
import json, sys
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    if d.get("hardwareProperties", {}).get("udid") == sys.argv[2]:
        print(d.get("connectionProperties", {}).get("tunnelState", "") + " " + d.get("deviceProperties", {}).get("name", ""))
' "$listing" "$1"
    rm -f "$listing"
}

push() {
    local udid=$1 name=$2 app=$3 log attempt
    log=$(mktemp)
    for attempt in 1 2; do
        if xcrun devicectl device install app --device "$udid" "$app" > "$log" 2>&1; then
            if [ "$attempt" = 1 ]; then echo "install: on $name"; else echo "install: on $name (second try)"; fi
            rm -f "$log"
            return 0
        fi
        echo "install: failed on $name (try $attempt):"
        { grep -iE 'error|fail|reason|denied|locked|timed out' "$log" || tail -5 "$log"; } | head -8 | sed 's/^/    /'
        [ "$attempt" = 2 ] && break
        case $(state_of "$udid") in
            "" | unavailable*) echo "install: $name went away, not retrying"; break ;;
        esac
        sleep 5
    done
    rm -f "$log"
    return 1
}
targets=${*:-macos ios}
for target in $targets; do
    case $target in
        macos)
            "$root/scripts/build.sh" macos Release
            app="$build/dd-macos/Build/Products/Release/Burrow.app"
            osascript -e 'quit app id "'"$(defaults read "$app/Contents/Info.plist" CFBundleIdentifier)"'"' 2> /dev/null || true
            rm -rf /Applications/Burrow.app
            ditto "$app" /Applications/Burrow.app
            echo "install: Mac app in /Applications"
            ;;
        ios)
            [ -n "${DEVICES:-}" ] || { echo "install: no DEVICES set in .local/settings.sh" >&2; exit 2; }
            "$root/scripts/build.sh" ios Release CODE_SIGNING_ALLOWED=NO
            app="$build/dd-ios/Build/Products/Release-iphoneos/Burrow.app"
            "$root/scripts/sign-ios.sh" "$app"
            for udid in $DEVICES; do
                state=$(state_of "$udid")
                name=${state#* }
                case $state in
                    "" | unavailable*) echo "install: skipped $udid (${name:-not paired}, not reachable)" ;;
                    *) push "$udid" "$name" "$app" || true ;;
                esac
            done
            ;;
        *) echo "install: unknown target $target" >&2; exit 2 ;;
    esac
done
