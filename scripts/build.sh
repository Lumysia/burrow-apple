#!/bin/bash
# Builds the app for one platform: macos, ios (a device, signed through Config/Local.xcconfig) or sim.
#   scripts/build.sh <macos|ios|sim> [Debug|Release] [build settings...]
set -euo pipefail
source "$(dirname "$0")/env.sh"
platform=${1:?usage: build.sh <macos|ios|sim> [Debug|Release]}
configuration=${2:-Debug}
shift $(( $# < 2 ? $# : 2 ))
case $platform in
    macos) destination="generic/platform=macOS"; products="$configuration" ;;
    ios) destination="generic/platform=iOS"; products="$configuration-iphoneos" ;;
    sim) destination="generic/platform=iOS Simulator"; products="$configuration-iphonesimulator" ;;
    *) echo "build: unknown platform $platform" >&2; exit 2 ;;
esac
"$root/scripts/burrow.sh"
xcodebuild -project "$root/Burrow.xcodeproj" -scheme Burrow -configuration "$configuration" -destination "$destination" \
    -derivedDataPath "$build/dd-$platform" -clonedSourcePackagesDirPath "$build/spm-clones" "$@" build -quiet
echo "build: $build/dd-$platform/Build/Products/$products/Burrow.app"
