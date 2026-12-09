# Burrow for Apple platforms

A native app for iPhone, iPad and Mac on top of [Burrow](https://github.com/Lumysia/burrow), a friends circle with no servers: one identity on several devices, friends, direct messages with attachments, groups, moments, profiles, delivery and read state, relays and push. Burrow's Rust core does the networking, cryptography and storage; its Swift package provides `BurrowKit` (the bindings and storage) and `BurrowModel` (observable app state shared by every Burrow app). This repo is the app: screens, navigation, platform integration and the app's own look.

## Layout

- `App/`: the one multiplatform app target (iOS, iPadOS, macOS). Thin: app entry, scenes, platform glue (notifications, share sheet, file import, background tasks).
- `Packages/`: local Swift packages holding the app's view state and SwiftUI views, testable with `swift test` on macOS.
- `scripts/`: building the Burrow package at the pinned version, building and installing the app.
- `docs/`: `architecture.md` (how it is built), `decisions.md` (choices and their reasons, grouped by system), `roadmap.md` (product scope), `queue.md` (known gaps and bugs), `progress/` (working notes of unfinished tasks).

Keep this list true when the layout changes.

## Checks

- `swift test` in each package under `Packages/`.
- `xcodebuild` builds of the app for iOS and macOS.
- The exact commands live in `scripts/` and in CI; keep this section pointing at them.

## Design rules

- **Burrow is the source of truth.** Friends, messages, groups, moments, profiles, devices and settings that sync live in Burrow and are read through `BurrowModel`. The app keeps no second copy of social data; it stores only its own local preferences (window layout, last open screen).
- **Shared state belongs upstream.** A state or behaviour any Burrow app would need (a new event, a derived list, a delivery state) is added to `BurrowModel` in the Burrow repo, released, and pinned here; it is never re-implemented in the app. The app's packages hold only what is about this app's screens.
- **The Burrow pin is one value.** The app depends on Burrow at one tagged version, defined once and read by the build scripts and the package manifest.
- **The app's taste is data.** The avatar set, colours, names and strings this app shows are passed into `BurrowModel` where it asks for them; nothing app-specific is pushed into Burrow.
- **One source for every platform.** One set of views adapts to the size class and platform idiom (`NavigationSplitView`, toolbars, sheets, menus). `#if os(...)` only where the operating system's API itself differs (for example, menu bar commands, `UIApplication` versus `NSApplication`), never to give a platform different behaviour.
- **Changes are pushed, not polled.** Views update from Burrow's events through `BurrowModel`'s observable state. No timers that re-read state.
- **Native first.** System controls, typography, materials, SF Symbols, Dynamic Type, keyboard navigation and drag and drop on Mac and iPad, context menus, swipe actions, share sheet, Photos and Files pickers, notifications with replies. A custom control only where the system has none.
- **Every flow has a test.** A user flow (creating an identity, linking a device, adding a friend, sending, editing and deleting a message, creating a group, posting a moment) has a logic test in the packages (view state, the model's rules). There are no UI tests, screenshots or simulator flows: the maintainer is the UI tester and checks the app by hand on real devices.

## Working on the project

- Examples, fixtures, tests and docs use made-up data only: nothing from a real person's notes, messages or life.
- Everything in the repo (code, docs, commits) is English, except translations.
- User-facing strings live in a String Catalog (`Localizable.xcstrings`) from the start. English and Simplified Chinese are full languages.
- Ordinary implementation choices are yours: decide, write the choice and its one-line reason under the right system group of `docs/decisions.md` (replacing any line it supersedes, no dates), and mention it in your report. Product decisions (what users get, scope, look) live in `docs/roadmap.md`; ask about those.
- If a requested approach looks weaker than an alternative, say so with the reason before building it.
- Report each state separately: implemented, tested (which checks, which real run), committed, pushed, CI. Say plainly what was not verified.
- Work only in this checkout. Temporary files go under the build folder or a git-ignored path and are removed when done.

## Delegating to subagents

Do the work yourself by default: design, code, fixes and review. Hand off only simple work that would burn your context for little (a mechanical sweep, a long log, a bulk rename), to a smaller model.

- A brief says what and why, not how: the goal, the decisions that apply, the constraints, which files it owns, the checks that decide "done", and a progress file to update after each step.
- Parallel subagents only on disjoint files. A subagent's summary is a claim: read its diff and rerun the checks.
- A reviewer is at least as strong as the writer and marks each finding *likely* (ordinary use: data loss, crash, wrong result) or *rare*. Fix the likely ones with a regression test; put rare ones in `docs/queue.md` unless the fix is cheap.

## Long work

- For work longer than a few steps, keep `docs/progress/<task>.md`: the goal, what is done, decisions, what is next, updated after each step so a fresh session resumes without redoing work. End it with `## Final`. When the work merges, move what lasts into the decisions and queue docs and delete the file.
- Finish the whole goal in one run. Leftovers and known bugs go into `docs/queue.md` the moment you find them.

## Before building

- Before writing any non-trivial component, look for a maintained library or a system framework that already does it. Check the licence (MIT/Apache/BSD/CC0 to ship; GPL and unlicensed work only as ideas), upkeep, and that it runs on our versions. Record the choice in `docs/decisions.md`.
- Take versions of Xcode, Swift, the SDKs and dependencies from current official sources, not memory.

## Code

- No backward compatibility while the app has no users: when a format or name changes, change it everywhere and delete the old one.
- Few general mechanisms, no special cases: no branches on a particular person, device, platform or content; no matching on error text. Fix the shared layer or the data, not one call site.
- Define each list, limit or constant once and derive variants from it.
- Reproduce a bug before fixing it.
- Split a file by responsibility before it grows past about 500 lines.
- No dead code, commented-out code or bare `TODO`; unfinished work is in `docs/queue.md`.
- No comments in code. Names and structure explain it; keep one only when the code cannot be understood without it or a tool reads it (`// swift-tools-version`, licence header).
- Tests and scripts that start long-lived processes end them on every exit path.
- If a test can't pass, explain why in the progress file. Never loosen an assertion to make it green.

## Apple platforms

- SwiftUI with Swift 6 language mode and strict concurrency; `@MainActor` on UI state, async/await, Observation. UIKit or AppKit only where SwiftUI can't do the job, wrapped in one small representable.
- Keep the app target thin; view state and views live in the local packages.
- Don't hand-edit `project.pbxproj`. Use folder-synchronized groups or the project generator the repo uses, so adding a file never touches the project file.
- Apple frameworks before third-party code. Dependencies come through Swift Package Manager only, pinned, each recorded in `docs/decisions.md` with its licence and reason.
- Tests use Swift Testing, in the packages only. No XCUITest target, no simulator runs.
- An install is build, sign and push, with only the package tests before it. Nothing slower stands between the maintainer and an install.
- Nothing about signing goes in the repo: no team ID, certificates, profiles or keys. Signing settings come from an untracked `Local.xcconfig`; `Local.xcconfig.example` is committed.
- Every permission has an honest usage string, and the privacy manifest lists every required-reason API the app and its packages use, updated in the same change that adds the API.
- The UI works with Dynamic Type up to the accessibility sizes, in light and dark mode, with VoiceOver labels on every control, on the smallest and largest supported iPhone, on iPad in every multitasking size, and in resizable Mac windows. After UI work, say what changed on screen so the maintainer can check it by hand.
- The minimum OS versions are a recorded decision in `docs/decisions.md`.

## Git

- Conventional Commits, one-line subjects, a body only when the why isn't obvious. The repo's local author identity is set on purpose; commit with it as configured.
- PR titles are Conventional Commit subjects; squash merges; whoever merges deletes the branch (`gh pr merge --squash --delete-branch`) and runs `git fetch --prune`.
- In GitHub Actions, reference actions by major tag (`@v5`), not by commit SHA.
- CI runs only what a change can affect: docs-only changes run nothing; macOS minutes are expensive, so the macOS job builds and tests once per pull request with SwiftPM and DerivedData cached.
- Versions follow semver from the commit types since the last tag; below 1.0, `feat` or a breaking change is a minor bump and `fix` a patch. `CHANGELOG.md` keeps an `Unreleased` section.
