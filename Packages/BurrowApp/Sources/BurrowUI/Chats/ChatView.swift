import SwiftUI
import UniformTypeIdentifiers
import BurrowModel

struct ChatView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    var conversation: String

    @State private var draft = Draft()
    @State private var details = false
    @State private var dropping = false

    private var messages: [ChatMessage] { circle.messages(with: conversation) }
    private var group: ChatGroup? { circle.group(conversation) }
    private var writeNote: LocalizedStringKey {
        if let group { return group.role == nil ? "You are no longer in this group." : "You can read this group but not write in it." }
        if conversation.hasPrefix(Friends.groupConversationPrefix) {
            return "This group hasn't reached this device yet. It arrives when your keeper device is online together with this one."
        }
        return "You can't write here: you are not friends."
    }

    private var canWrite: Bool {
        circle.isSavedMessages(conversation) || (group?.canWrite ?? circle.list.friends.contains { $0.id == conversation })
    }

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                LazyVStack(spacing: 6) {
                    if circle.hasEarlier(with: conversation) {
                        Button("Earlier Messages") { Task { await circle.loadEarlier(with: conversation) } }
                            .buttonStyle(.bordered)
                            .padding(.vertical, 8)
                    }
                    ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in
                        if index == 0 || !Calendar.current.isDate(messages[index - 1].sent, inSameDayAs: message.sent) {
                            Text(message.sent, format: .dateTime.weekday(.wide).day().month(.wide))
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                                .padding(.top, 12)
                        }
                        MessageRow(message: message, conversation: conversation,
                                   showsAuthor: group != nil && !message.mine && (index == 0 || messages[index - 1].author != message.author),
                                   draft: $draft)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .defaultScrollAnchor(.bottom)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.last?.id) { _, last in
                guard let last else { return }
                withAnimation { scroller.scrollTo(last, anchor: .bottom) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if canWrite {
                Composer(conversation: conversation, draft: $draft)
            } else {
                Text(writeNote)
                    .font(.footnote).foregroundStyle(.secondary)
                    .padding()
            }
        }
        .overlay {
            if dropping {
                RoundedRectangle(cornerRadius: 16).strokeBorder(.tint, style: StrokeStyle(lineWidth: 3, dash: [8]))
                    .padding(8)
                    .allowsHitTesting(false)
            }
        }
        .dropDestination(for: URL.self) { urls, _ in
            draft.add(urls.filter(\.isFileURL).compactMap { try? Staging.copy($0) })
            return !urls.isEmpty
        } isTargeted: { dropping = $0 }
        .navigationTitle(circle.title(of: conversation))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .toolbar {
            if !circle.isSavedMessages(conversation) {
                ToolbarItem(placement: .primaryAction) {
                    Button("Details", systemImage: "info.circle") { details = true }
                }
            }
        }
        .sheet(isPresented: $details) {
            NavigationStack {
                if let group {
                    GroupDetailView(group: group)
                } else if let person = circle.person(conversation) {
                    FriendDetailView(person: person)
                }
            }
            .presentationSizing(.form)
        }
        .overlay(alignment: .top) {
            if let error = circle.chatError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .padding(10)
                    .glassEffect(.regular.tint(.red.opacity(0.3)), in: .capsule)
                    .padding(.top, 6)
                    .onTapGesture { circle.chatError = nil }
            }
        }
        .task {
            circle.show(conversation)
            await circle.openChat(with: conversation)
        }
        .onDisappear {
            circle.hide(conversation)
            circle.closeChat(with: conversation)
        }
    }
}
