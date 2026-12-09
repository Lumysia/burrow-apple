# Queue

Known gaps and bugs, in no particular order.

- Message search covers only conversations opened in this session and each conversation's last message: Burrow has no search call over stored history yet.
- iOS keeps Burrow running only while the app is in front; a closed iPhone app learns of new messages when opened or through the ntfy app's notification.
- LAN discovery on iOS needs the multicast entitlement, which Apple grants on request; without it devices on one network still meet through relays and the DHT.
- Which conversations a chat list shows (people with messages, groups the person is in, and groups not on this device yet only when they hold messages) and the fallback titles for people and groups this device doesn't know live in `FriendsCircle`; they belong in BurrowModel so every Burrow app agrees.
- The sync screen's progress counts messages the other device said were missing; when its numbers don't match what arrives, the screen still closes 8 s after the last batch, or offers to continue after 30 s without an answer.
- Burrow v0.46.0 adds wire versions (`Person.compat`, `OwnDevice.compat`, `Notice.theyNeedUpdate`/`.weNeedUpdate`). Friend rows, device rows, invite cards and joins should say "X's app needs an update" or "Update this app" instead of offering a button that can't work. Comes with the next Burrow pin.
- Comments can't be deleted: Burrow has no call to delete a moment comment yet (it needs a core change carried to friends). Once it does, comment rows get a trailing Delete swipe and menu item for one's own comments and for any comment on one's own moment.
- Comment rows have Reply in their context menu and on tap, but no swipe: a swipe works on a whole List row, and comments sit inside the moment's row.
