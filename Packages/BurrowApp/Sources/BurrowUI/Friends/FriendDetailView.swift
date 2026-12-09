import SwiftUI
import BurrowModel

struct FriendDetailView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    var person: Person

    @State private var nickname = ""
    @State private var confirming: FriendAction?

    private var current: Person { circle.person(person.id) ?? person }
    private var isFriend: Bool { circle.list.friends.contains { $0.id == person.id } }
    private var isRequest: Bool { circle.list.requests.contains { $0.id == person.id } }
    private var isBlocked: Bool { circle.blocked.contains { $0.id == person.id } }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 10) {
                    AvatarView(person: current, size: 96)
                    Text(current.displayName).font(.title2.bold())
                    if !current.nickname.isEmpty {
                        Text("Calls themselves \(current.ownName)").font(.subheadline).foregroundStyle(.secondary)
                    }
                    PresenceText(person: current).font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            if isRequest {
                Section {
                    Button("Accept Friend Request") { Task { await circle.perform(.accept, on: current) } }
                    Button("Decline", role: .destructive) { Task { await circle.perform(.decline, on: current) } }
                }
            }
            if isFriend {
                Section {
                    Button("Send a Message", systemImage: "bubble.left") {
                        dismiss()
                        router.showChat(current.id)
                    }
                }
                Section {
                    TextField("Nickname", text: $nickname, prompt: Text(current.ownName))
                        .onSubmit { circle.setNickname(nickname, for: current) }
                    Toggle("Favourite", isOn: Binding(get: { current.favorite }, set: { circle.setFavorite($0, for: current) }))
                    Toggle("Mute", isOn: Binding(get: { current.muted }, set: { muted in Task { await circle.setMuted(muted, for: current) } }))
                } footer: {
                    Text("Only you and your own devices see the nickname. Muted friends send no notifications.")
                }
            }
            Section("Friend code") {
                LabeledContent("Code") {
                    Text(current.friendCode).font(.body.monospaced()).textSelection(.enabled)
                }
                Button("Copy Code", systemImage: "doc.on.doc") { Pasteboard.copy(current.friendCode) }
            }
            Section {
                if isFriend {
                    Button("Remove Friend", role: .destructive) { confirming = .remove }
                }
                if isBlocked {
                    Button("Unblock") { Task { await circle.perform(.unblock, on: current) } }
                } else {
                    Button("Block", role: .destructive) { confirming = .block }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(current.displayName)
        .onAppear { nickname = current.nickname }
        .onChange(of: person.id) { nickname = current.nickname }
        .onDisappear { if nickname != current.nickname { circle.setNickname(nickname, for: current) } }
        .confirmationDialog(confirmTitle, isPresented: confirmingShown, titleVisibility: .visible) {
            if let confirming {
                Button(confirming == .block ? "Block" : "Remove", role: .destructive) {
                    Task { await circle.perform(confirming, on: current) }
                }
            }
        } message: {
            Text(confirming == .block ? "They can no longer reach you, and your friendship ends." : "You stop being friends on all your devices.")
        }
    }

    private var confirmTitle: String {
        confirming == .block ? String(localized: "Block \(current.displayName)?") : String(localized: "Remove \(current.displayName)?")
    }

    private var confirmingShown: Binding<Bool> {
        Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } })
    }
}
