import SwiftUI
import BurrowModel

struct StorageView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var used: UInt64?

    static let gigabyte: UInt64 = 1 << 30
    static let caps: [UInt64?] = [nil, gigabyte, 5 * gigabyte, 10 * gigabyte, 0]

    var body: some View {
        Form {
            Section {
                LabeledContent("In use") {
                    if let used { Text(used.formatted(.byteCount(style: .file))) } else { ProgressView() }
                }
                Picker("Keep at most", selection: Binding(get: { circle.storageCap }, set: { cap in
                    Task {
                        await circle.setStorageCap(cap)
                        used = await circle.storageUsed()
                    }
                })) {
                    ForEach(Self.caps, id: \.self) { cap in
                        switch cap {
                        case nil: Text("2 GB (standard)")
                        case 0?: Text("No limit")
                        case let bytes?: Text(bytes.formatted(.byteCount(style: .file)))
                        }
                    }
                }
            } footer: {
                Text("Photos and files from your chats and moments, and what this device keeps for friends who are away. When it fills up, what is kept for friends goes first, then the oldest downloads. Your own files stay.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Storage")
        .task { used = await circle.storageUsed() }
    }
}

struct MailboxesSection: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var link = ""

    var body: some View {
        Section {
            ForEach(circle.mailboxes, id: \.self) { mailbox in
                Text(mailbox).font(.caption.monospaced()).lineLimit(1).truncationMode(.middle)
                    .swipeActions {
                        Button("Remove", systemImage: "trash", role: .destructive) { Task { await circle.removeMailbox(mailbox) } }
                    }
                    .contextMenu {
                        Button("Remove", systemImage: "trash", role: .destructive) { Task { await circle.removeMailbox(mailbox) } }
                    }
            }
            HStack {
                TextField("Mailbox link from a friend", text: $link).autocorrectionDisabled()
                Button("Add") { Task { if await circle.addMailbox(link) { link = "" } } }
                    .disabled(link.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Toggle("Offer a Mailbox", isOn: Binding(get: { circle.volunteerLink != nil }, set: { on in
                Task { if on { await circle.volunteerMailbox() } else { await circle.stopVolunteering() } }
            }))
            if let volunteer = circle.volunteerLink {
                ShareLink(item: volunteer) { Label("Share Mailbox Link", systemImage: "square.and.arrow.up") }
            }
        } header: {
            Text("Mailboxes")
        } footer: {
            Text("A mailbox keeps messages for you while all your devices are away, on a device of someone you trust that is always on. Offer one only on a device that stays on and online.")
        }
    }
}
