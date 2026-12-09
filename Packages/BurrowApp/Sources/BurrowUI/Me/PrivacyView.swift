import SwiftUI
import BurrowModel

struct PrivacyView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var receipts = true

    var body: some View {
        Form {
            VisibilitySection()
            Section {
                Toggle("Read Receipts", isOn: Binding(get: { receipts }, set: { on in
                    receipts = on
                    Task { await circle.setReadReceipts(on) }
                }))
            } footer: {
                Text("Friends see how far you read, and you see how far they did. Turning it off works both ways.")
            }
            Section("Blocked") {
                if circle.blocked.isEmpty {
                    Text("Nobody is blocked.").foregroundStyle(.secondary)
                }
                ForEach(circle.blocked) { person in
                    HStack {
                        Text(person.friendCode.isEmpty ? person.id : person.friendCode).font(.body.monospaced())
                        Spacer()
                        Button("Unblock") { Task { await circle.perform(.unblock, on: person) } }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Privacy")
        .task { receipts = await circle.readReceipts() }
    }
}
