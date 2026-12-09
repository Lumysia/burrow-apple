# Sourced by the other scripts. Settings, all optional, from the environment or the untracked .local/settings.sh:
#   EXTERNAL_BUILD_DIR  build output on another disk, used when it is writable
#   BUILD_CAP_GB        size cap of the build folder (default 40 on another disk, 12 in the checkout)
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
[ -f "$root/.local/settings.sh" ] && source "$root/.local/settings.sh"
export PATH="$HOME/.cargo/bin:$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
mkdir -p "$root/build"
if [ -n "${EXTERNAL_BUILD_DIR:-}" ] && mkdir -p "$EXTERNAL_BUILD_DIR" 2> /dev/null && [ -w "$EXTERNAL_BUILD_DIR" ]; then
    ln -sfn "$EXTERNAL_BUILD_DIR" "$root/build/external"
    build="$root/build/external"
    cap_gb=${BUILD_CAP_GB:-40}
else
    rm -f "$root/build/external"
    build="$root/build/local"
    cap_gb=${BUILD_CAP_GB:-12}
fi
mkdir -p "$build"
used_gb=$(du -sg "$build/" 2> /dev/null | awk '{print $1}')
if [ "${used_gb:-0}" -gt "$cap_gb" ]; then
    echo "env: $build holds ${used_gb} GB (cap $cap_gb GB), removing derived data and the Cargo target"
    rm -rf "$build"/dd-* "$build/cargo"
fi
pin=$(tr -d '[:space:]' < "$root/BURROW_VERSION")
vendor="$root/Vendor/burrow-$pin"
