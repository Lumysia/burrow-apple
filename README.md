# Burrow

A friends circle for iPhone, iPad and Mac with no servers in between, built on [Burrow](https://github.com/Lumysia/burrow): one identity on all your devices, friends, messages with photos and files, groups, moments and profiles, passed directly from device to device.

## Building

Needs a Mac with Xcode 27.2 or later and [rustup](https://rustup.rs) (Burrow's core is Rust).

```sh
scripts/burrow.sh          # fetch and build Burrow at the pinned version (once per version)
scripts/test.sh            # package tests, then the UI flow tests on a simulator
scripts/build.sh macos     # or ios, sim
```

Signing for your own devices goes in an untracked `Config/Local.xcconfig` (see `Config/Local.xcconfig.example`). `scripts/install.sh` builds a release and installs it into `/Applications` and onto the connected devices listed in `.local/settings.sh` (`DEVICES="<udid> ..."`).

## Licence

SPDX-License-Identifier: AGPL-3.0-or-later

AGPL-3.0-or-later with an app store permission (see [LICENSE-EXCEPTION.md](LICENSE-EXCEPTION.md)).
