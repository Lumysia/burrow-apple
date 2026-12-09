# Queue

Known gaps and bugs, in no particular order.

- Message search covers only conversations opened in this session and each conversation's last message: Burrow has no search call over stored history yet.
- iOS keeps Burrow running only while the app is in front; a closed iPhone app learns of new messages when opened or through the ntfy app's notification.
- LAN discovery on iOS needs the multicast entitlement, which Apple grants on request; without it devices on one network still meet through relays and the DHT.
