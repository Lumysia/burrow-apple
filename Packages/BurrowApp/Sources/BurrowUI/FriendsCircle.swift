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
    public weak var alerting: Alerting?
    public var active = true
    public private(set) var visible: [String: Int] = [:]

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
        super.handle(event)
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
        person(id)?.displayName ?? String(localized: "Someone")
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
