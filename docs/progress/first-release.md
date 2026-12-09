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

- Milestone 1 merged and installed. Branch `feat/moments-replies`, pinned to Burrow v0.45.0. It adds moments, replies, invite links, ntfy wake-ups, storage, mailboxes and recovery key restore. Saved Messages are pinned first in the chat list. After linking, a full-screen sync view shows a real progress bar; it is bounded and can be skipped. Fixes from first real use: empty or unknown conversations are hidden, left groups are hidden, there are no anonymous rows, and the name typed while linking sticks. Being built and tested now.
- End-to-end check `scripts/e2e.sh`: the app in a simulator links to a `burrow` program keeper (another Burrow app of the same person) with a typed device name, gets a friend's message and answers.
- Burrow v0.45.0 (#182) released: `BurrowEvent.syncing`, BurrowModel `historySync`, the link-time name kept until the rename succeeds, and groups the person left are no longer handed to a newly linked device.

## Next

- Merge and install milestone 2.
- Pin Burrow v0.45.1 once it is out: another of the person's devices adds a newly linked device to her groups when the keeper is away.
