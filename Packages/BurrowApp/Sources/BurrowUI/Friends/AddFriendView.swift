import SwiftUI
import BurrowKit
import BurrowModel

struct AddFriendView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var found: FoundPerson?
    @State private var searching = false
    @State private var sent = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("XXXX-XXXX-XXXX-XXXX", text: $code)
                        .font(.body.monospaced())
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.characters)
                        #endif
                        .onSubmit(find)
                        .onChange(of: code) { found = nil; sent = false }
                    Button(action: find) {
                        if searching { ProgressView() } else { Text("Find") }
                    }
                    .disabled(FriendsCircle.friendCode(code) == nil || searching)
                    Button("Paste Invite Link", systemImage: "doc.on.clipboard") { pasteInvite() }
                } header: {
                    Text("Add someone")
                } footer: {
                    Text("Type their friend code, or paste the invite link they gave you.")
                }
                if let found {
                    Section {
                        HStack(spacing: 12) {
                            AvatarView(person: Person(id: found.person, username: found.name, color: found.color,
                                                      avatar: found.preset.map(Avatar.preset)), size: 48)
                            Text(found.name).font(.headline)
                            Spacer()
                            if sent {
                                Label("Sent", systemImage: "checkmark").foregroundStyle(.secondary)
                            } else {
                                Button("Send Request") {
                                    Task { sent = await circle.sendRequest(to: found) }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    }
                }
                if let notice = circle.notice {
                    Section { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
                }
                OwnCodeSection()
            }
            .formStyle(.grouped)
            .navigationTitle("Add Friend")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .onDisappear { circle.notice = nil }
        }
        .presentationSizing(.form)
    }

    private func find() {
        guard FriendsCircle.friendCode(code) != nil, !searching else { return }
        searching = true
        Task {
            found = await circle.findPerson(code: code)
            searching = false
        }
    }

    private func pasteInvite() {
        guard let link = Pasteboard.text?.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        Task {
            if await circle.sendRequest(invite: link) { dismiss() }
        }
    }
}

struct OwnCodeSection: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        Section {
            VStack(spacing: 14) {
                if !circle.invite.isEmpty, let qr = PlatformImage.qr(circle.invite) {
                    qr.resizable().scaledToFit().frame(maxWidth: 200)
                        .accessibilityLabel("Your invite link as a QR code")
                }
                Text(circle.me?.friendCode ?? "")
                    .font(.title3.monospaced().bold())
                    .textSelection(.enabled)
                HStack {
                    Button("Copy Code", systemImage: "doc.on.doc") { Pasteboard.copy(circle.me?.friendCode ?? "") }
                    if !circle.invite.isEmpty {
                        ShareLink(item: circle.invite) { Label("Share Invite", systemImage: "square.and.arrow.up") }
                    }
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            NavigationLink { InvitesView() } label: {
                Label("Invite Links", systemImage: "link")
            }
        } header: {
            Text("Your friend code")
        } footer: {
            Text("Anyone with your code or invite link can ask to be your friend. You decide whether to accept.")
        }
    }
}

struct InviteView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    var link: String
    @State private var sending = false

    private var invite: BurrowInvite? { readInvite(link: link) }

    var body: some View {
        NavigationStack {
            Form {
                if let invite {
                    Section {
                        LabeledContent("Friend code", value: (try? personFriendCode(id: invite.person)) ?? "")
                    } footer: {
                        Text("Send a friend request to whoever gave you this link. They see your name and decide.")
                    }
                    Section {
                        Button {
                            sending = true
                            Task {
                                if await circle.sendRequest(invite: link) { dismiss() }
                                sending = false
                            }
                        } label: {
                            if sending { ProgressView() } else { Text("Send Friend Request") }
                        }
                        .disabled(sending)
                    }
                } else {
                    Text("That is not an invite link.")
                }
                if let notice = circle.notice {
                    Section { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Invite")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
        }
        .presentationSizing(.form)
    }
}
