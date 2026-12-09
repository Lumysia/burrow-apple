# Burrow

A friends circle for iPhone, iPad and Mac with no servers in between, built on [Burrow](https://github.com/Lumysia/burrow): one identity on all your devices, friends, messages with photos and files, groups, moments and profiles, passed directly from device to device.

## Building

Needs a Mac with Xcode 27.2 or later and [rustup](https://rustup.rs) (Burrow's core is Rust).

```sh
scripts/burrow.sh          # fetch and build Burrow at the pinned version (once per version)
scripts/test.sh            # package tests, then the UI flow tests on a simulator
scripts/build.sh macos     # or ios, sim
```

Signing for your own devices goes in an untracked `Config/Local.xcconfig` (see `Config/Local.xcconfig.example`) when you build in Xcode. `scripts/install.sh` builds a release, signs it with `scripts/sign-ios.sh` (a `.p12` and a provisioning profile, no keychain, so it also works over SSH; needs [rcodesign](https://github.com/indygreg/apple-platform-rs)) and installs it into `/Applications` and onto the connected devices listed in the untracked `.local/settings.sh`:

```sh
DEVICES="<udid> <udid>"
SIGNING_P12=/path/to/development.p12
SIGNING_P12_PASSWORD_FILE=/path/to/password
SIGNING_PROFILE=/path/to/profile.mobileprovision
```

## Licence

SPDX-License-Identifier: AGPL-3.0-or-later

AGPL-3.0-or-later with an app store permission (see [LICENSE-EXCEPTION.md](LICENSE-EXCEPTION.md)).
