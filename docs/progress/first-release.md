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

- Milestone 1 merged and installed. Branch `feat/moments-replies` (Burrow v0.41.0): moments, replies, invite links, ntfy wake-ups, storage, mailboxes, recovery key; plus fixes from the first real use: empty or unknown conversations, bounded pull to refresh, a sync screen after linking, devices named "Burrow on <device>". Mac and simulator builds green, 16 package tests, UI flows on iPhone and iPad simulators with screenshots.
- End-to-end check `scripts/e2e.sh`: the app in a simulator links to a `burrow` program keeper (another Burrow app of the same person) with a typed device name, gets a friend's message and answers.
- Burrow branch `feat/history-sync-progress`: `BurrowEvent.syncing` with how much history is coming, BurrowModel `historySync`, and the name chosen while linking kept until the rename succeeds. Release after the Saved messages release.

## Next

- Merge and install milestone 2. Saved messages pinned at the top of the chat list once Burrow releases it. Real progress bar on the sync screen once the syncing event is released.
