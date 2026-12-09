import SwiftUI
import BurrowModel

struct SearchResults {
    var people: [Person]
    var groups: [ChatGroup]
    var messages: [(conversation: String, message: ChatMessage)]

    @MainActor
    init(_ query: String, in circle: FriendsCircle) {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            people = []; groups = []; messages = []
            return
        }
        func matches(_ text: String) -> Bool { text.localizedStandardContains(query) }
        people = circle.list.sortedFriends.filter {
            matches($0.displayName) || matches($0.ownName) || matches($0.friendCode)
        }
        groups = circle.groups.filter { $0.role != nil && matches($0.name) }
        var found: [String: (conversation: String, message: ChatMessage)] = [:]
        for (conversation, list) in circle.chats {
            for message in list where !message.retracted && (matches(message.text) || message.attachments.contains { matches($0.name) }) {
                found[message.id] = (conversation, message)
            }
        }
        for chat in circle.chatList {
            if let last = chat.last, !last.retracted, matches(last.text) { found[last.id] = (chat.person, last) }
        }
        messages = found.values.sorted { $0.message.sent > $1.message.sent }
    }
}

struct SearchView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router

    var body: some View {
        @Bindable var router = router
        let results = SearchResults(router.search, in: circle)
        NavigationStack {
            List {
                if !results.people.isEmpty {
                    Section("Friends") {
                        ForEach(results.people) { person in
                            Button { router.showFriend(person.id) } label: { FriendRow(person: person) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                if !results.groups.isEmpty {
                    Section("Groups") {
                        ForEach(results.groups) { group in
                            Button { router.showChat(group.conversation) } label: {
                                Label { Text(group.name) } icon: { GroupAvatar(group: group, size: 28) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !results.messages.isEmpty {
                    Section("Messages") {
                        ForEach(results.messages, id: \.message.id) { hit in
                            Button { router.showChat(hit.conversation) } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(circle.title(of: hit.conversation)).font(.headline)
                                        Spacer()
                                        Text(hit.message.sent, format: .dateTime.day().month().hour().minute())
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Text(hit.message.text).lineLimit(2).foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .overlay {
                if router.search.isEmpty {
                    ContentUnavailableView("Search Burrow", systemImage: "magnifyingglass",
                                           description: Text("Friends, groups and the messages you have opened."))
                } else if results.people.isEmpty && results.groups.isEmpty && results.messages.isEmpty {
                    ContentUnavailableView.search(text: router.search)
                }
            }
            .navigationTitle("Search")
        }
        .searchable(text: $router.search, prompt: Text("Friends, groups, messages"))
    }
}
