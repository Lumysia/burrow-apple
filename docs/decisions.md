# Decisions

Choices and their reasons, grouped by system. A new choice replaces the line it supersedes.

## Platforms and toolchain

- Minimum iOS, iPadOS and macOS 26: the first releases with Liquid Glass and the system controls the app is designed around, and what its first users run.
- Built with Xcode 27.2 (Swift 6.4, SDKs 27.2), the current release; Swift 6 language mode with complete concurrency checking in the app and its package.
- Apple silicon only on the Mac and in the simulator (`ARCHS = arm64`): Burrow builds its core for arm64 there.
- One multiplatform app target (iPhone, iPad, Mac), not Mac Catalyst or "Designed for iPad": native AppKit-backed SwiftUI on the Mac.
- The project file is Xcode 27.2's JSON format (`project.xcproj`) with a synchronized folder (`App/`): readable, reviewable, and adding a file never touches it, so no project generator is needed. It opens only in Xcode 27 or later.
- Build settings live in `Config/*.xcconfig`; signing in Xcode comes from an untracked `Config/Local.xcconfig`. The Mac app is signed to run locally unless that file says otherwise.
- Scripted device installs build unsigned and sign with rcodesign (apple-codesign, MPL-2.0, maintained by Gregory Szorc) from a `.p12` and a profile: `codesign` needs the identity in a keychain of the GUI session, which an SSH session or a CI runner does not have.
- The Info.plist is generated from build settings, merged with `Config/Info.plist` for what settings cannot say (the `burrow:` URL scheme).

## Burrow

- Pinned to one tagged release in `BURROW_VERSION` (v0.41.0); `scripts/burrow.sh` fetches the tag and builds its xcframework once per tag into the build folder, and links it as `Vendor/burrow`, the one path the package manifest names (SwiftPM caches manifests, so the manifest must not read the pin itself).
- The macOS and iOS device slices are what ships; the simulator slice is built for previews only. There are no UI tests: the maintainer checks the app by hand on real devices, so an install waits only on the package tests.
- `FriendsCircle` subclasses BurrowModel's `Friends` only for this app's own state: notifications, which chats are on screen, and visibility. Everything social is read from `Friends`.
- Visibility ("show me as online") is a Burrow setting (`circle.hidden`), so it follows the person to all their devices; friends see a person at their most active device, so a per-device switch would not hide them.
- Profile fields and notes use the `circle.` prefix (`circle.preset`, `circle.color`, `circle.nickname`, `circle.favorite`): `burrow.` is reserved for Burrow's own settings.
- The avatar set is animals drawn as emoji, the colours a soft pastel palette, device rings eight named colours; all in `Look+Burrow.swift`.

## App structure

- Views and view state live in the local package `Packages/BurrowApp` (`BurrowUI`); the app target holds the entry point, notifications and assets.
- Navigation: a `TabView` with the sidebar-adaptable style (tab bar on iPhone, sidebar on iPad and Mac), each tab a `NavigationSplitView` or `NavigationStack`; each window owns a `Router`, so iPad and Mac windows navigate on their own; a chat can open in its own window.
- User-facing strings live in the app's String Catalog (`App/Localizable.xcstrings`) and the package's views look them up in the main bundle, so views use plain string literals.
- Outgoing files are copied into a staging folder before sending and removed after, because Burrow seals a copy into its own store and the picked file may be a temporary or security-scoped one.
- Notifications are local ones posted from Burrow's events while the app runs; replying from a notification sends through the same `Friends.send`.

## Licence and distribution

- AGPL-3.0-or-later with an additional permission for app store distribution (`LICENSE-EXCEPTION.md`), so the app may be published in app stores while its source stays available to every recipient.

## Dependencies

- None beyond Burrow and Apple's frameworks: SwiftUI, PhotosUI, QuickLook, CoreImage (QR codes), UserNotifications.

## Continuous integration

- One macOS job per pull request on the `xcode-27` runner, only when app files change (paths filter; docs-only changes run nothing): package tests and a Mac build. Burrow's built package is cached by its pin, SwiftPM and derived data by the manifests.
- The devcontainer gives Swift tooling for editing the packages; building them needs a Mac, since Burrow ships as an xcframework and the views use SwiftUI.
- This app's devices are named "Burrow on <device>" (editable when linking, renamed once after creating), so a person who also runs another Burrow app on the same device can tell the two apart in their device list.
