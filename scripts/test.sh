#!/bin/bash
# Runs the package logic tests. There are no UI tests: the maintainer checks the app by hand on real devices.
set -euo pipefail
source "$(dirname "$0")/env.sh"
"$root/scripts/burrow.sh"
swift test --package-path "$root/Packages/BurrowApp" --scratch-path "$build/spm-tests"
