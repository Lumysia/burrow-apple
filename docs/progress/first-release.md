# First release

Goal: the native Burrow app for iPhone, iPad and Mac with every capability in `docs/roadmap.md`, tests green, installed on the maintainer's devices.

## Milestones

1. Skeleton, Burrow pin, identity create/recover/link, friends, direct messages; tests green; installed.
2. Everything else in the roadmap; installs at sensible points.

## Done

- Roadmap inventory (`docs/roadmap.md`).
- Project: Xcode 27.2 JSON project (`Burrow.xcodeproj/project.xcproj`) with synchronized folders `App/` and `UITests/`, settings in `Config/*.xcconfig`, local package `Packages/BurrowApp`.
- Burrow pin `BURROW_VERSION` (v0.39.0), `scripts/burrow.sh` builds it once per tag into the build folder and links `Vendor/burrow-<tag>`.

## Next

- App code for milestone 1, first build on a Mac, simulator screenshots.

## Upstream (Burrow, BurrowModel)

- v0.40.0 planned: reply (`replyTo`), moments state, invites, mailboxes, push targets, storage cap.
