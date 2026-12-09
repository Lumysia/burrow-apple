# First release

Goal: the native Burrow app for iPhone, iPad and Mac with every capability in `docs/roadmap.md`, tests green, installed on the maintainer's devices.

## Milestones

1. Skeleton, Burrow pin, identity create/recover/link, friends, direct messages; tests green; installed.
2. Everything else in the roadmap; installs at sensible points.

## Done

- Roadmap inventory, decisions, architecture, queue, README, CHANGELOG, CI, dependabot, devcontainer.
- Project: Xcode 27.2 JSON project with synchronized folders; arm64 only on Mac and simulator (Burrow's slices).
- Branch `feat/first-release` (milestone 1, pinned to Burrow v0.39.0): every milestone-1 screen; Mac and simulator builds succeed; 12 package tests pass; string catalog with Simplified Chinese (272 keys, all user-facing ones translated).
- Branch `feat/moments-replies` (on top of it): moments, replies, invite links, ntfy wake-ups, storage, mailboxes, recovery key restore. Needs the Burrow release below.
- Burrow branch `feat/model-moments-reply` rebased on v0.40.0 (BurrowModel: replies, moments, invites, mailboxes, push targets, storage cap, restoreRoot); to be released as v0.41.0.

## In flight

- UI flow test (first launch, create identity) with screenshots on the simulator: first run failed because the welcome choices read as title plus detail; fixed, rerunning.
- Burrow v0.40.0 binaries building on the Mac, then BurrowModel tests of the branch against them.

## Next

- Screenshots looked at, then install milestone 1.
- Release Burrow v0.41.0, pin it, build `feat/moments-replies` against it, sync new strings into the catalog with translations, test, install.
- Two-person check with the `burrow` command-line program as a friend: request, accept, message both ways, reply, attachment.
