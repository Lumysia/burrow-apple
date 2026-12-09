import SwiftUI
import BurrowModel

struct ChatsView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @State private var clearing: String?

    var body: some View {
        @Bindable var router = router
        NavigationSplitView {
            List(selection: $router.conversation) {
                ForEach(circle.visibleChats) { chat in
                    ConversationRow(chat: chat)
                        .tag(chat.person)
                        .contextMenu { menu(for: chat) }
                        .swipeActions(edge: .trailing) {
                            if circle.isSavedMessages(chat.person) {
                                Button("Clear History", systemImage: "eraser", role: .destructive) { clearing = chat.person }
                            } else {
                                Button("Delete", systemImage: "trash", role: .destructive) { clearing = chat.person }
                            }
                        }
                        .swipeActions(edge: .leading) {
                            if let friend = circle.person(chat.person) {
                                Button(friend.muted ? "Unmute" : "Mute", systemImage: friend.muted ? "bell" : "bell.slash") {
                                    Task { await circle.setMuted(!friend.muted, for: friend) }
                                }
                                .tint(.indigo)
                            }
                        }
                }
            }
            .overlay {
                if circle.visibleChats.isEmpty {
                    ContentUnavailableView("No Chats Yet", systemImage: "bubble.left.and.bubble.right",
                                           description: Text("Start one from a friend, or make a group."))
                }
            }
            .navigationTitle("Chats")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("New", systemImage: "square.and.pencil") {
                        Button("New Group", systemImage: "person.3") { router.sheet = .newGroup }
                        Button("Add Friend", systemImage: "person.badge.plus") { router.sheet = .addFriend }
                    }
                }
            }
            .refreshable { await circle.refreshNow() }
            .overlay(alignment: .bottom) { ReachingBanner() }
            .confirmationDialog(clearingSaved ? "Clear Saved Messages on all your devices?" : "Delete this conversation on all your devices?",
                                isPresented: clearingShown, titleVisibility: .visible) {
                Button(clearingSaved ? "Clear History" : "Delete Conversation", role: .destructive) {
                    if let clearing { Task { await circle.clearConversation(clearing) } }
                }
            }
        } detail: {
            if let conversation = router.conversation {
                ChatView(conversation: conversation)
                    .id(conversation)
                    .detailPage()
            } else {
                ContentUnavailableView("Choose a Chat", systemImage: "bubble.left.and.bubble.right")
            }
        }
    }

    @ViewBuilder private func menu(for chat: ChatConversation) -> some View {
        OpenWindowButton(conversation: chat.person)
        if let friend = circle.person(chat.person) {
            Button(friend.muted ? "Unmute" : "Mute", systemImage: friend.muted ? "bell" : "bell.slash") {
                Task { await circle.setMuted(!friend.muted, for: friend) }
            }
        }
        if let friend = circle.person(chat.person), !circle.list.friends.contains(where: { $0.id == friend.id }) {
            Button("Block", systemImage: "hand.raised", role: .destructive) { Task { await circle.perform(.block, on: friend) } }
        }
        if circle.isSavedMessages(chat.person) {
            Button("Clear History", systemImage: "eraser", role: .destructive) { clearing = chat.person }
        } else {
            Button("Delete Conversation", systemImage: "trash", role: .destructive) { clearing = chat.person }
        }
    }

    private var clearingSaved: Bool { clearing.map(circle.isSavedMessages) ?? false }

    private var clearingShown: Binding<Bool> {
        Binding(get: { clearing != nil }, set: { if !$0 { clearing = nil } })
    }
}

struct OpenWindowButton: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.supportsMultipleWindows) private var multipleWindows
    var conversation: String

    var body: some View {
        if multipleWindows {
            Button("Open in New Window", systemImage: "macwindow.badge.plus") { openWindow(value: conversation) }
        }
    }
}

struct ConversationRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    var chat: ChatConversation

    var body: some View {
        HStack(spacing: 12) {
            if circle.isSavedMessages(chat.person) {
                Image(systemName: "bookmark.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.gradient, in: .circle)
                    .accessibilityHidden(true)
            } else if let group = circle.group(chat.person) {
                GroupAvatar(group: group, size: 44)
            } else {
                AvatarView(person: circle.person(chat.person), size: 44)
            }
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(circle.title(of: chat.person)).font(.headline).lineLimit(1)
                    if chat.muted {
                        Image(systemName: "bell.slash.fill").font(.caption).foregroundStyle(.secondary)
                            .accessibilityLabel("Muted")
                    }
                    Spacer(minLength: 4)
                    if let sent = chat.last?.sent {
                        Text(sent, format: .relative(presentation: .named, unitsStyle: .abbreviated))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                HStack(alignment: .firstTextBaseline) {
                    Text(lastLine).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                    Spacer(minLength: 4)
                    if chat.unread > 0 {
                        Text("\(chat.unread)")
                            .font(.caption.bold()).monospacedDigit()
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(chat.muted ? Color.secondary : Color.accentColor, in: .capsule)
                            .foregroundStyle(.white)
                            .accessibilityLabel("\(chat.unread) unread")
                    }
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var lastLine: String {
        guard let last = chat.last else {
            return circle.isSavedMessages(chat.person) ? String(localized: "Notes, links and files for yourself, on all your devices") : ""
        }
        if last.retracted { return String(localized: "Message deleted") }
        let text = FriendsCircle.preview(text: last.text, attachments: last.attachments.map(\.mime))
        if last.mine && !circle.isSavedMessages(chat.person) { return String(localized: "You: \(text)") }
        if circle.group(chat.person) != nil { return "\(circle.displayName(of: last.author)): \(text)" }
        return text
    }
}

struct ReachingBanner: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        if circle.reaching {
            Label("Still reaching your devices and friends…", systemImage: "antenna.radiowaves.left.and.right")
                .font(.footnote)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .glassEffect(.regular, in: .capsule)
                .padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
