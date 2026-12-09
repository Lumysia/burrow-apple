# First release

Goal: the native Burrow app for iPhone, iPad and Mac with every capability in `docs/roadmap.md`, tests green, installed on the maintainer's devices.

## Milestones

1. Skeleton, Burrow pin, identity create/recover/link, friends, direct messages; tests green; installed.
2. Everything else in the roadmap; installs at sensible points.

## Done

- Roadmap inventory (`docs/roadmap.md`), decisions, architecture, queue, README, CHANGELOG, CI, dependabot, devcontainer.
- Project: Xcode 27.2 JSON project (`Burrow.xcodeproj/project.xcproj`) with synchronized folders `App/` and `UITests/`; reads in `xcodebuild -list`.
- Burrow pin `BURROW_VERSION` (v0.39.0); `scripts/burrow.sh` built it on the Mac (macos, ios, ios-sim slices).
- Milestone 1 screens written (branch `feat/first-release`): welcome (create, link, recover), recovery phrase, chats with composer, attachments, edit, unsend, delete, delivery and read state, friends with requests, detail, add by code and invite link, groups with members and roles, profile editor, devices with linking, privacy, network with relays and network check, search, notifications with reply, multiple windows, menu commands.
- Keychain-free device signing (`scripts/sign-ios.sh`, rcodesign) since an SSH session has no keychain.

## In flight

- First Mac build and package tests (milestone 1 code).
- Burrow branch `feat/model-moments-reply` (BurrowModel: replies, moments, invites, mailboxes, push targets, storage cap, restoreRoot), to be tested against the v0.39.0 binaries, then released as v0.40.0.
- App code for those (stashed on the working copy until the pin moves): moments tab and composer, reply in chats, invite links, notifications (ntfy), storage, mailboxes, restoring the recovery key.

## Next

- Fix the first build's errors, screenshots on the simulator and the Mac, string catalog with Simplified Chinese, install milestone 1.
- Release Burrow v0.40.0, move the pin, land the stashed screens, install again.
