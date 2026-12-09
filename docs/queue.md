# Queue

Known gaps and bugs, in no particular order.

- Message search covers only conversations opened in this session and each conversation's last message: Burrow has no search call over stored history yet.
- iOS keeps Burrow running only while the app is in front; a closed iPhone app learns of new messages when opened or through the ntfy app's notification.
- LAN discovery on iOS needs the multicast entitlement, which Apple grants on request; without it devices on one network still meet through relays and the DHT.
- Which conversations a chat list shows (people with messages, groups the person is in, and groups not on this device yet only when they hold messages) and the fallback titles for people and groups this device doesn't know live in `FriendsCircle`; they belong in BurrowModel so every Burrow app agrees.
- The sync screen after linking shows a spinner and counts until Burrow reports how much history is coming (`BurrowEvent.syncing`, in the release after v0.44.0); then a real progress bar.
- The Mac app has no screenshots in the checks: UI tests on the Mac would take over the maintainer's screen.
