import Foundation
import BurrowKit
import BurrowModel

public struct CircleAlert: Equatable, Sendable {
    public enum Kind: String, Sendable { case message, request, accepted, moment, comment }

    public var kind: Kind
    public var conversation: String?
    public var title: String
    public var body: String
}

@MainActor
public protocol Alerting: AnyObject {
    func post(_ alert: CircleAlert)
}

@MainActor
public final class FriendsCircle: Friends {
    public struct Joining: Equatable, Sendable {
        public var received = 0
        public var conversations: Set<String> = []
        public var heard = false
    }

    public weak var alerting: Alerting?
    public var active = true
    public private(set) var visible: [String: Int] = [:]
    @Published public private(set) var reaching = false
    @Published public var joining: Joining?

    static let refreshPatience: Duration = .seconds(8)

    public convenience init() {
        self.init(look: .burrow, relays: Relays(file: AppFolders.data().appendingPathComponent("relays.json")))
    }

    static let hiddenKey = "circle.hidden"

    public static var appDeviceLabel: String { String(localized: "Burrow on \(deviceLabel)") }

    public func createIdentity(name: String) async {
        await create(name: name)
        guard let mine = devices.first(where: \.this), mine.label != Self.appDeviceLabel else { return }
        await renameDevice(mine.device, label: Self.appDeviceLabel)
    }

    public var hidden: Bool { setting(Self.hiddenKey) == "1" }

    public func setHidden(_ hidden: Bool) {
        objectWillChange.send()
        setSetting(Self.hiddenKey, hidden ? "1" : nil)
        applyPresence()
    }

    public override func didOpen() {
        settingsObservers = [{ [weak self] in
            self?.objectWillChange.send()
            self?.applyPresence()
        }]
        applyPresence()
    }

    private func applyPresence() {
        setPresence(.online, friends: hidden ? .offline : nil)
    }

    public func show(_ conversation: String) { visible[conversation, default: 0] += 1 }

    public func hide(_ conversation: String) {
        visible[conversation, default: 1] -= 1
        if visible[conversation] == 0 { visible[conversation] = nil }
    }

    public override func handle(_ event: BurrowEvent) {
        if let alert = alert(for: event) { alerting?.post(alert) }
        if case .history(let person, let added) = event, joining != nil {
            joining?.received += Int(added)
            joining?.conversations.insert(person)
        }
        if case .syncing(_, _, let messages) = event, let now = joining {
            if messages == 0 && now.received == 0 { joining = nil } else { joining?.heard = true }
        }
        super.handle(event)
    }

    public func linkAndJoin(name: String) async {
        await linkThisDevice(name: name)
        if ready { joining = Joining() }
    }

    public var visibleChats: [ChatConversation] {
        var saved: [ChatConversation] = []
        if let mine = savedMessages {
            saved = [chatList.first { $0.person == mine } ?? ChatConversation(person: mine, unread: 0, last: nil, muted: false)]
        }
        return saved + chatList.filter { chat in
            guard !isSavedMessages(chat.person) else { return false }
            guard chat.person.hasPrefix(Self.groupPrefix) else { return chat.last != nil }
            guard let group = group(chat.person) else { return chat.last != nil }
            return group.role != nil
        }
    }

    public func title(of conversation: String) -> String {
        if isSavedMessages(conversation) { return String(localized: "Saved Messages") }
        if let group = group(conversation) { return group.name }
        if conversation.hasPrefix(Self.groupPrefix) { return String(localized: "A group not on this device yet") }
        return displayName(of: conversation)
    }

    public static let groupPrefix = "group-"

    public func refreshNow() async {
        let work = Task { await reload() }
        reaching = true
        let finished = await withTaskGroup(of: Bool.self) { race in
            race.addTask { await work.value; return true }
            race.addTask { try? await Task.sleep(for: Self.refreshPatience); return false }
            let first = await race.next() ?? false
            race.cancelAll()
            return first
        }
        if finished {
            reaching = false
        } else {
            Task {
                await work.value
                reaching = false
            }
        }
    }

    func alert(for event: BurrowEvent) -> CircleAlert? {
        switch event {
        case .message(let conversation, let entry, let muted):
            guard !entry.mine, !muted, !(active && visible[conversation] != nil) else { return nil }
            let author = displayName(of: entry.author)
            let text = Self.preview(text: entry.text, attachments: entry.attachments.map(\.mime))
            if let group = group(conversation) {
                return CircleAlert(kind: .message, conversation: conversation, title: group.name, body: "\(author): \(text)")
            }
            return CircleAlert(kind: .message, conversation: conversation, title: author, body: text)
        case .request(let person, let name):
            return CircleAlert(kind: .request, conversation: nil, title: String(localized: "Friend request"),
                         body: String(localized: "\(name.isEmpty ? displayName(of: person) : name) wants to be friends."))
        case .accepted(let person, let name):
            return CircleAlert(kind: .accepted, conversation: person, title: name.isEmpty ? displayName(of: person) : name,
                         body: String(localized: "You are friends now."))
        case .moment(let info):
            return alert(for: info)
        default:
            return nil
        }
    }

    private func alert(for info: MomentInfo) -> CircleAlert? {
        let id = info.moment.map { String(format: "%02x", $0) }.joined()
        guard let known = moments.first(where: { $0.id == id }) else {
            guard !info.mine else { return nil }
            return CircleAlert(kind: .moment, conversation: nil, title: displayName(of: info.owner),
                               body: info.text.isEmpty ? String(localized: "Shared a moment.") : info.text)
        }
        guard info.mine, info.comments.count > known.comments.count,
              let newest = info.comments.max(by: { $0.sent < $1.sent }), newest.by != me?.id else { return nil }
        return CircleAlert(kind: .comment, conversation: nil, title: String(localized: "\(displayName(of: newest.by)) commented"),
                           body: newest.text)
    }

    public func displayName(of id: String) -> String {
        if let person = person(id) { return person.displayName }
        let code = (try? personFriendCode(id: id)).map { String($0.prefix(9)) } ?? String(id.prefix(8))
        return String(localized: "Not a friend · \(code)")
    }

    public nonisolated static func preview(text: String, attachments mimes: [String]) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        guard let first = mimes.first else { return "" }
        if mimes.count > 1 { return String(localized: "\(mimes.count) files") }
        if first.hasPrefix("image/") { return String(localized: "Photo") }
        if first.hasPrefix("video/") { return String(localized: "Video") }
        if first.hasPrefix("audio/") { return String(localized: "Audio") }
        return String(localized: "File")
    }
}
