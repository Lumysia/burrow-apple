import SwiftUI
import BurrowModel

struct FriendsView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        let directory = circle.directory
        let favorites = circle.list.sortedFriends.filter(\.favorite)
        NavigationSplitView {
            List(selection: $router.friend) {
                if !directory.requests.isEmpty {
                    Section("Requests") {
                        ForEach(directory.requests) { person in
                            RequestRow(person: person).tag(person.id)
                        }
                    }
                }
                if !favorites.isEmpty {
                    Section("Favourites") {
                        ForEach(favorites) { FriendRow(person: $0).tag($0.id) }
                    }
                }
                if !directory.online.isEmpty {
                    Section("Online") {
                        ForEach(directory.online.filter { !$0.favorite }) { FriendRow(person: $0).tag($0.id) }
                    }
                }
                if !directory.offline.isEmpty {
                    Section("Offline") {
                        ForEach(directory.offline.filter { !$0.favorite }) { FriendRow(person: $0).tag($0.id) }
                    }
                }
                if !directory.groups.isEmpty {
                    Section("Groups") {
                        ForEach(directory.groups) { group in
                            Button { router.showChat(group.conversation) } label: {
                                Label {
                                    VStack(alignment: .leading) {
                                        Text(group.name)
                                        Text("\(group.members) members").font(.caption).foregroundStyle(.secondary)
                                    }
                                } icon: { GroupAvatar(group: group, size: 32) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !circle.list.sent.isEmpty {
                    Section("Waiting for an answer") {
                        ForEach(circle.list.sent) { person in
                            Label(person.friendCode.isEmpty ? person.id : person.friendCode, systemImage: "hourglass")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .overlay {
                if circle.list.friends.isEmpty && circle.list.requests.isEmpty {
                    ContentUnavailableView {
                        Label("No Friends Yet", systemImage: "person.2")
                    } description: {
                        Text("Give someone your friend code or invite link, or type theirs.")
                    } actions: {
                        Button("Add Friend") { router.sheet = .addFriend }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Friends")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Friend", systemImage: "person.badge.plus") { router.sheet = .addFriend }
                }
            }
            .refreshable { await circle.refreshNow() }
            .overlay(alignment: .bottom) { ReachingBanner() }
        } detail: {
            NavigationStack {
                if let id = router.friend, let person = circle.person(id) {
                    FriendDetailView(person: person).id(id).detailPage()
                } else {
                    ContentUnavailableView("Choose a Friend", systemImage: "person.2")
                }
            }
        }
    }
}

struct FriendRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    var person: Person

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(person: person, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(person.displayName).font(.body)
                    if person.favorite { Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow).accessibilityLabel("Favourite") }
                    if person.muted { Image(systemName: "bell.slash.fill").font(.caption).foregroundStyle(.secondary).accessibilityLabel("Muted") }
                }
                PresenceText(person: person).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .contextMenu {
            Button("Message", systemImage: "bubble.left") { router.showChat(person.id) }
            Button(person.favorite ? "Remove from Favourites" : "Add to Favourites", systemImage: person.favorite ? "star.slash" : "star") {
                circle.setFavorite(!person.favorite, for: person)
            }
            Button(person.muted ? "Unmute" : "Mute", systemImage: person.muted ? "bell" : "bell.slash") {
                Task { await circle.setMuted(!person.muted, for: person) }
            }
            OpenWindowButton(conversation: person.id)
        }
        .swipeActions(edge: .leading) {
            Button(person.favorite ? "Unfavourite" : "Favourite", systemImage: person.favorite ? "star.slash" : "star") {
                circle.setFavorite(!person.favorite, for: person)
            }
            .tint(.yellow)
        }
        .swipeActions(edge: .trailing) {
            Button("Message", systemImage: "bubble.left") { router.showChat(person.id) }.tint(.accentColor)
        }
    }
}

struct PresenceText: View {
    var person: Person

    var body: some View {
        switch person.status {
        case .online, .active: Text("Online")
        case .offline:
            if let seen = person.lastSeen {
                Text("Seen \(seen, format: .relative(presentation: .named))")
            } else {
                Text("Not seen yet")
            }
        }
    }
}

struct RequestRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    var person: Person

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(person: person, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(person.displayName)
                Text(person.friendCode).font(.caption.monospaced()).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Decline", systemImage: "xmark") { Task { await circle.perform(.decline, on: person) } }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
            Button("Accept", systemImage: "checkmark") { Task { await circle.perform(.accept, on: person) } }
                .labelStyle(.iconOnly)
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.circle)
        }
    }
}
