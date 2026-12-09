# Queue

Known gaps and bugs, in no particular order.

- Message search covers only conversations opened in this session and each conversation's last message: Burrow has no search call over stored history yet.
- iOS keeps Burrow running only while the app is in front; a closed iPhone app learns of new messages when opened or through the ntfy app's notification.
- LAN discovery on iOS needs the multicast entitlement, which Apple grants on request; without it devices on one network still meet through relays and the DHT.
- Which conversations a chat list shows (people with messages, groups the person is in, and groups not on this device yet only when they hold messages) and the fallback titles for people and groups this device doesn't know live in `FriendsCircle`; they belong in BurrowModel so every Burrow app agrees.
- The sync screen's progress counts messages the other device said were missing; when its numbers don't match what arrives, the screen still closes 8 s after the last batch, or offers to continue after 30 s without an answer.
- The Mac app has no screenshots in the checks: UI tests on the Mac would take over the maintainer's screen.
- Burrow v0.46.0 adds wire versions (`Person.compat`, `OwnDevice.compat`, `Notice.theyNeedUpdate`/`.weNeedUpdate`). Friend rows, device rows, invite cards and joins should say "X's app needs an update" or "Update this app" instead of offering a button that can't work. Comes with the next Burrow pin.
