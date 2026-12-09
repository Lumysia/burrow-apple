# Roadmap

What people get in the app. Every capability Burrow offers has a screen here; the platform basics make it feel like an app of the system it runs on. "Burrow" says where the capability comes from (the Rust core through BurrowKit, or BurrowModel); "upstream" marks what BurrowModel still needs before the app can show it.

## Identity and devices

| Capability | Burrow | Where in the app |
| --- | --- | --- |
| Create an identity, shown its 24-word recovery phrase once | `Friends.create`, `recoveryPhrase` | Welcome, then the phrase sheet |
| Recover an identity from the phrase on a fresh device | `Friends.recover` | Welcome |
| Link this device to an identity on another device (code, link, QR, four matching words) | `Friends.linkThisDevice`, `linking` | Welcome |
| Add another device from this one, optionally handing it the keeper role | `Friends.addDevice` | Settings, Devices |
| Device list with presence, last seen, keeper, ring colour | `devices` | Settings, Devices |
| Rename a device, change its ring colour | `renameDevice`, `setRing` | Settings, Devices |
| Remove a device (keeper only) | `removeDevice` | Settings, Devices |
| Forget this device (delete everything here) | `forget` | Settings, Devices |
| Restore the root on a keeper that lost it | `restoreRoot` (upstream) | Settings, Devices |

The app never creates an identity by itself: the first launch offers create, recover or link, and waits for the person.

## Profile

| Capability | Burrow | Where |
| --- | --- | --- |
| Name, avatar preset (this app's set), avatar colour | `setName`, `setAvatar`, `setAvatarColor` | Me |
| Profile picture (square, at most 64 KiB) | `setPicture`, `AvatarSquare` | Me |
| Friend code to give out, with copy and share | `me.friendCode` | Me, Add friend |
| Visibility: online, invisible to friends | `setPresence` | Me, Settings |

## Friends

| Capability | Burrow | Where |
| --- | --- | --- |
| Find someone by friend code and send a request | `findPerson`, `sendRequest(to:)` | Add friend |
| Invite links: default link, links with uses and expiry, revoke | `invite`, `newInvite`, `revokeInvite` (upstream) | Add friend |
| Incoming requests: accept, decline; sent requests | `list.requests`, `list.sent`, `perform` | Friends |
| Friend list ordered by favourite, presence, name, with last seen | `list.sortedFriends`, `lastSeen` | Friends |
| Nickname, favourite, mute | `setNickname`, `setFavorite`, `setMuted` | Friend detail |
| Remove, block, unblock, blocked list | `perform` | Friend detail, Settings |

## Messages

| Capability | Burrow | Where |
| --- | --- | --- |
| Conversation list with unread counts and last message | `chatList` | Chats |
| Direct messages: text, photos, files (up to 16 per message) with caption | `send`, `send(files:)` | Chat |
| Reply to a message | `replyTo` (upstream) | Chat |
| Edit and unsend own messages, delete for me, clear a conversation | `edit`, `deleteForEveryone`, `deleteForMe`, `clearConversation` | Chat |
| Delivery state: clock, held, delivered; read by | `delivery`, `readers(of:)` | Chat |
| Read receipts on or off (reciprocal) | `setReadReceipts` | Settings |
| Attachments download with progress, pause and resume, cancel | `download`, `chatTransfers` | Chat |
| Earlier messages page in | `loadEarlier` | Chat |
| Saved messages: a chat with yourself on all your own devices, pinned at the top of the list | upstream (in progress in Burrow) | Chats |

## Groups

| Capability | Burrow | Where |
| --- | --- | --- |
| Create a group from friends | `createGroup` | Chats |
| Group chat with everything a direct chat has | same calls, `conversation` | Chat |
| Members and roles (reader, member, inviter, admin); add, remove, change role | `members(of:)`, `add`, `remove`, `setRole` | Group detail |
| Rename, leave | `rename`, `leave` | Group detail |

## Moments

| Capability | Burrow | Where |
| --- | --- | --- |
| Feed of friends' moments (kept 30 days) | `moments` (upstream) | Moments |
| Post with text and photos to all friends, chosen friends or a group | `postMoment` (upstream) | Moments |
| Comment, like, delete own | `commentMoment`, `likeMoment`, `deleteMoment` (upstream) | Moments |

## Network and wake-ups

| Capability | Burrow | Where |
| --- | --- | --- |
| Relays and boards: add (probed), remove, restore defaults | `addRelay`, `removeRelay`, `restoreRelays` | Settings, Network |
| Network check to copy for whoever helps | `networkCheck` | Settings, Network |
| Mailboxes: add a friend's mailbox, volunteer one | `addMailbox`, `volunteerMailbox` (upstream) | Settings, Network |
| Push through ntfy (UnifiedPush, Gotify, webhook targets) | `setPush` (upstream) | Settings, Notifications |
| Attachment storage used and its cap | `storageUsed`, `setStorageCap` (upstream) | Settings, Storage |

## App and platform

| Capability | Where |
| --- | --- |
| Notifications for messages, requests and moments, with reply from the notification; unread badge | System notifications |
| Search friends, groups and loaded messages | Search tab, Find command |
| Share sheet for invite links, friend codes, files and photos | Everywhere it applies |
| Photos and Files pickers, drag and drop into a chat and out of it | Chat, Moments, Me |
| Context menus and swipe actions on chats, messages and friends | Lists |
| Keyboard shortcuts and menu commands on Mac and iPad | Menus |
| Several windows on iPad and Mac, a chat in its own window | Scenes |
| English and Simplified Chinese | Everywhere |
| Dynamic Type, VoiceOver, light and dark mode, every size class | Everywhere |

## Not in scope

- Rooms and public rooms (Burrow's game sessions): no use in a friends circle yet.
- Message search across history not loaded on screen: Burrow has no search call yet (`docs/queue.md`).
