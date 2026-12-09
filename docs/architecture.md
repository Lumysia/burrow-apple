# Architecture

```
App (target Burrow)                  entry point, scenes, notifications, assets, privacy manifest
  └─ BurrowUI (Packages/BurrowApp)   views and view state
       └─ BurrowModel, BurrowKit     Burrow's Swift package at the pinned tag (Vendor/burrow-<tag>/apple)
            └─ BurrowFFI             Burrow's Rust core as an xcframework
```

## State

- One `FriendsCircle` per process (a `Friends` from BurrowModel) is the app's state: identity, devices, friends, conversations, groups, transfers, notices. It is an `ObservableObject`, shared with every window as an environment object, and changes only through Burrow's events and the calls views make on it.
- Each window has its own `Router` (`@Observable`): the selected tab, chat and friend, the open sheet and the search text. Menu commands reach the focused window's router through a focused scene value.
- The app keeps no social data of its own. Its only local preferences are SwiftUI's scene storage.

## Screens

| Tab | Root | Detail |
| --- | --- | --- |
| Chats | conversation list | `ChatView` with `Composer`, `MessageRow`, `AttachmentView` |
| Friends | requests, favourites, online, offline, groups | `FriendDetailView`, `AddFriendView` |
| Me | profile, visibility, own code, settings | `ProfileEditor`, `DevicesView`, `PrivacyView`, `NetworkView` |
| Search | friends, groups, loaded messages | jumps to the chat or friend |

Before an identity exists, `WelcomeView` offers create, link and recover; the recovery phrase sheet shows once after creating or recovering.

## Platform glue

- `Notifier` (app target) posts a notification for each `CircleAlert` that `FriendsCircle` derives from Burrow's events, offers a reply action, routes a tap to the chat, and keeps the app badge at the unread count.
- `burrow://friend/...` (invites) and `burrow://link/...` (linking offers) open the matching sheet.
