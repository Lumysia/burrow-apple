#!/bin/bash
# Signs a built iOS app for development with an identity from a .p12 file and a provisioning profile, without a
# keychain, so it works over SSH and in CI. Needs rcodesign (apple-codesign). Settings from .local/settings.sh:
#   SIGNING_P12, SIGNING_P12_PASSWORD_FILE, SIGNING_PROFILE
#   scripts/sign-ios.sh <Burrow.app>
set -euo pipefail
source "$(dirname "$0")/env.sh"
app=${1:?usage: sign-ios.sh <app>}
: "${SIGNING_P12:?}" "${SIGNING_P12_PASSWORD_FILE:?}" "${SIGNING_PROFILE:?}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
openssl smime -inform der -verify -noverify -in "$SIGNING_PROFILE" -out "$work/profile.plist" 2> /dev/null
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")
team=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$work/profile.plist")
cat > "$work/entitlements.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>application-identifier</key><string>$team.$bundle</string>
  <key>com.apple.developer.team-identifier</key><string>$team</string>
  <key>get-task-allow</key><true/>
  <key>keychain-access-groups</key><array><string>$team.$bundle</string></array>
</dict></plist>
PLIST
cp "$SIGNING_PROFILE" "$app/embedded.mobileprovision"
rcodesign sign --p12-file "$SIGNING_P12" --p12-password-file "$SIGNING_P12_PASSWORD_FILE" --team-name "$team" \
    --entitlements-xml-file "$executable:$work/entitlements.plist" "$app" > "$work/sign.log" 2>&1 || { cat "$work/sign.log" >&2; exit 1; }
echo "sign: $app signed for $team.$bundle"
