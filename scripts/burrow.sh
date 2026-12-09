#!/bin/bash
# Fetches Burrow at the tag in BURROW_VERSION and builds its Swift package (bindings and BurrowFFI.xcframework) once
# per tag, then links it as Vendor/burrow-<tag>, the path Packages/BurrowApp/Package.swift reads.
#   APPLE_PLATFORMS  slices to build (default "macos ios ios-sim")
#   BURROW_SOURCE    a Burrow checkout with its Swift package already built, used instead of the tag (for working on both)
set -euo pipefail
source "$(dirname "$0")/env.sh"
if [ -n "${BURROW_SOURCE:-}" ]; then
    mkdir -p "$root/Vendor"
    ln -sfn "$BURROW_SOURCE" "$vendor"
    echo "burrow: Vendor/burrow-$pin is $BURROW_SOURCE"
    exit 0
fi
platforms=${APPLE_PLATFORMS:-macos ios ios-sim}
place="$build/burrow/$pin"
stamp="$place/.built"
if [ ! -f "$stamp" ] || [ "$(cat "$stamp")" != "$platforms" ]; then
    rm -rf "$place"
    mkdir -p "$build/burrow"
    for attempt in 1 2 3 4 5; do
        git clone --quiet --depth 1 --branch "$pin" https://github.com/Lumysia/burrow.git "$place" && break
        rm -rf "$place"; [ "$attempt" = 5 ] && exit 1; sleep 10
    done
    (cd "$place" && CARGO_TARGET_DIR="$build/cargo" APPLE_PLATFORMS="$platforms" ./apple.sh)
    echo "$platforms" > "$stamp"
fi
mkdir -p "$root/Vendor"
find "$root/Vendor" -maxdepth 1 -name 'burrow-*' ! -name "burrow-$pin" -exec rm -f {} +
ln -sfn "$place" "$vendor"
echo "burrow: $pin ready at Vendor/burrow-$pin"
