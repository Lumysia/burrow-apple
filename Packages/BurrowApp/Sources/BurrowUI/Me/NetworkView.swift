import SwiftUI
import BurrowModel

struct NetworkView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var report: String?
    @State private var checking = false

    var body: some View {
        Form {
            RelayListSection(relays: circle.relays, kind: .relay)
            RelayListSection(relays: circle.relays, kind: .board)
            MailboxesSection()
            Section {
                Button {
                    checking = true
                    Task {
                        report = await circle.networkCheck()
                        checking = false
                    }
                } label: {
                    HStack {
                        Text("Check the Network")
                        if checking { Spacer(); ProgressView() }
                    }
                }
                .disabled(checking)
                if let report {
                    Text(report)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                    HStack {
                        Button("Copy", systemImage: "doc.on.doc") { Pasteboard.copy(report) }
                        ShareLink(item: report) { Label("Share", systemImage: "square.and.arrow.up") }
                    }
                }
            } footer: {
                Text("Shows how this device reaches relays, boards, your devices and your friends. It holds no messages: copy it to whoever helps you.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Network")
    }
}

private struct RelayListSection: View {
    @EnvironmentObject private var circle: FriendsCircle
    @ObservedObject var relays: Relays
    var kind: Relays.Kind
    @State private var adding = ""
    @State private var problem: String?
    @State private var unreachable: String?

    var body: some View {
        Section {
            ForEach(relays.list(kind), id: \.self) { url in
                HStack {
                    Text(url).font(.callout.monospaced()).lineLimit(1).truncationMode(.middle)
                    if relays.isDefault(url, kind) {
                        Spacer()
                        Text("Built in").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .swipeActions {
                    if relays.canRemove(kind) {
                        Button("Remove", systemImage: "trash", role: .destructive) { Task { await circle.removeRelay(url, kind) } }
                    }
                }
                .contextMenu {
                    Button("Copy", systemImage: "doc.on.doc") { Pasteboard.copy(url) }
                    if relays.canRemove(kind) {
                        Button("Remove", systemImage: "trash", role: .destructive) { Task { await circle.removeRelay(url, kind) } }
                    }
                }
            }
            TextField(kind == .relay ? "https://relay.example.org" : "wss://nostr.example.org", text: $adding)
                .autocorrectionDisabled()
                .onSubmit { add(anyway: false) }
            if let problem { Text(problem).font(.footnote).foregroundStyle(.red) }
            if !relays.usesDefaults(kind) {
                Button("Restore Built-in List") { Task { await circle.restoreRelays(kind) } }
            }
        } header: {
            Text(kind == .relay ? "Relays" : "Boards")
        } footer: {
            Text(kind == .relay
                 ? "Relays carry traffic when two devices can't reach each other directly. This list is for this device only."
                 : "Boards help your devices and friends find each other. Without any, the DHT still does.")
        }
        .confirmationDialog("Couldn't reach it", isPresented: unreachableShown, titleVisibility: .visible) {
            Button("Add Anyway") { add(anyway: true) }
        } message: {
            Text(unreachable ?? "")
        }
    }

    private func add(anyway: Bool) {
        Task {
            switch await circle.addRelay(adding, kind, anyway: anyway) {
            case .added: adding = ""; problem = nil; unreachable = nil
            case .notAnAddress: problem = String(localized: "That is not an address of this kind.")
            case .already: problem = String(localized: "It is already in the list.")
            case .unreachable(let note): unreachable = note
            }
        }
    }

    private var unreachableShown: Binding<Bool> { Binding(get: { unreachable != nil }, set: { if !$0 { unreachable = nil } }) }
}
