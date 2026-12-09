import SwiftUI
import BurrowModel

struct NotificationsView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var kind = PushChoice.Kind.ntfy
    @State private var url = ""
    @State private var token = ""

    static let maxTargets = 4

    private var ntfy: PushChoice? { circle.push.first { $0.kind == .ntfy } }

    var body: some View {
        Form {
            Section {
                Toggle("Wake Me Through ntfy", isOn: Binding(get: { ntfy != nil }, set: { on in
                    Task {
                        let others = circle.push.filter { $0.kind != .ntfy }
                        await circle.setPush(on ? others + [PushChoice.ntfy()] : others)
                    }
                }))
                if let ntfy, let subscribe = Self.subscribeLink(ntfy.url) {
                    Link(destination: subscribe) { Label("Subscribe in the ntfy App", systemImage: "bell.badge") }
                    LabeledContent("Topic") {
                        Text(ntfy.url).font(.caption.monospaced()).textSelection(.enabled).lineLimit(1).truncationMode(.middle)
                    }
                    Button("Copy Topic", systemImage: "doc.on.doc") { Pasteboard.copy(ntfy.url) }
                }
            } footer: {
                Text("While Burrow is closed it can't hear your friends. With this on and the free ntfy app subscribed to your topic, a friend's device sends \"Something new in Burrow\" when they write to you. Keep the topic to yourself: anyone who knows it can ping you.")
            }
            Section {
                ForEach(circle.push, id: \.self) { target in
                    LabeledContent(target.kind.title) {
                        Text(target.url).font(.caption.monospaced()).lineLimit(1).truncationMode(.middle)
                    }
                    .swipeActions {
                        Button("Remove", systemImage: "trash", role: .destructive) {
                            Task { await circle.setPush(circle.push.filter { $0 != target }) }
                        }
                    }
                    .contextMenu {
                        Button("Remove", systemImage: "trash", role: .destructive) {
                            Task { await circle.setPush(circle.push.filter { $0 != target }) }
                        }
                    }
                }
                if circle.push.count < Self.maxTargets {
                    Picker("Service", selection: $kind) {
                        ForEach(PushChoice.Kind.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    TextField("https://", text: $url).autocorrectionDisabled()
                    if kind == .gotify {
                        SecureField("Application token", text: $token)
                    }
                    Button("Add Target") {
                        let target = PushChoice(kind: kind, url: url.trimmingCharacters(in: .whitespaces), token: kind == .gotify ? token : nil)
                        Task {
                            if await circle.setPush(circle.push + [target]) { url = ""; token = "" }
                        }
                    }
                    .disabled(!url.hasPrefix("https://"))
                }
            } header: {
                Text("Wake-up targets")
            } footer: {
                Text("Up to four public https addresses: ntfy, UnifiedPush, Gotify or a webhook. They are for this device only.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Notifications")
    }

    static func subscribeLink(_ topic: String) -> URL? {
        guard let url = URL(string: topic), let host = url.host() else { return nil }
        return URL(string: "ntfy://\(host)\(url.path())")
    }
}

extension PushChoice.Kind {
    var title: LocalizedStringResource {
        switch self {
        case .ntfy: "ntfy"
        case .unifiedPush: "UnifiedPush"
        case .gotify: "Gotify"
        case .webhook: "Webhook"
        }
    }
}
