import SwiftUI
import BurrowModel

struct InvitesView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var uses = 1
    @State private var days = 1
    @State private var making = false

    static let useChoices = [1, 5, 0]
    static let dayChoices = [1, 7]

    var body: some View {
        Form {
            Section {
                Picker("People", selection: $uses) {
                    ForEach(Self.useChoices, id: \.self) { count in
                        if count == 0 { Text("Anyone with the link") } else { Text("\(count) people") }
                    }
                }
                Picker("Works for", selection: $days) {
                    ForEach(Self.dayChoices, id: \.self) { Text("\($0) days") }
                }
                Button {
                    making = true
                    Task {
                        await circle.newInvite(uses: uses == 0 ? nil : uses, days: days)
                        making = false
                    }
                } label: {
                    if making { ProgressView() } else { Text("Make a Link") }
                }
                .disabled(making)
            } header: {
                Text("New link")
            } footer: {
                Text("A link that stops working after it was used or when it runs out. Your plain invite link keeps working.")
            }
            Section("Links") {
                if circle.invites.isEmpty {
                    Text("No links yet.").foregroundStyle(.secondary)
                }
                ForEach(circle.invites) { invite in
                    InviteRow(invite: invite)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Invite Links")
        .onAppear { circle.loadInvites() }
    }
}

private struct InviteRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    var invite: Invite

    private var spent: Bool { invite.expires < Date() || invite.uses.map { invite.used >= $0 } == true }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                if let uses = invite.uses {
                    Text("Used \(invite.used) of \(uses)")
                } else {
                    Text("Used \(invite.used) times")
                }
                Group {
                    if spent {
                        Text("No longer works")
                    } else {
                        Text("Works until \(invite.expires, format: .dateTime.day().month().hour().minute())")
                    }
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !spent {
                ShareLink(item: invite.link) { Image(systemName: "square.and.arrow.up") }
                    .accessibilityLabel("Share")
            }
        }
        .swipeActions {
            Button("Revoke", systemImage: "xmark.circle", role: .destructive) { Task { await circle.revokeInvite(invite) } }
        }
        .contextMenu {
            Button("Copy Link", systemImage: "doc.on.doc") { Pasteboard.copy(invite.link) }
            Button("Revoke", systemImage: "xmark.circle", role: .destructive) { Task { await circle.revokeInvite(invite) } }
        }
    }
}
