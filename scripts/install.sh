#!/bin/bash
# Builds a Release and installs it: the Mac app into /Applications, and the iOS app onto each device in DEVICES
# (UDIDs, from .local/settings.sh) that is connected now. Devices that are away are skipped and named.
#   scripts/install.sh [macos] [ios]
set -euo pipefail
source "$(dirname "$0")/env.sh"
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
            listing=$(mktemp)
            xcrun devicectl list devices --json-output "$listing" > /dev/null
            for udid in $DEVICES; do
                state=$(python3 -c '
import json, sys
for d in json.load(open(sys.argv[1]))["result"]["devices"]:
    if d.get("hardwareProperties", {}).get("udid") == sys.argv[2]:
        print(d.get("connectionProperties", {}).get("tunnelState", "") + " " + d.get("deviceProperties", {}).get("name", ""))
' "$listing" "$udid")
                name=${state#* }
                case $state in
                    "" | unavailable*) echo "install: skipped $udid (${name:-not paired}, not reachable)" ;;
                    *)
                        if xcrun devicectl device install app --device "$udid" "$app" > /dev/null 2>&1; then
                            echo "install: on $name"
                        else
                            echo "install: failed on $name"
                        fi
                        ;;
                esac
            done
            rm -f "$listing"
            ;;
        *) echo "install: unknown target $target" >&2; exit 2 ;;
    esac
done
