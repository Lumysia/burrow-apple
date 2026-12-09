import Foundation
import Observation

@Observable
@MainActor
public final class Router {
    public enum Tab: String, Hashable, Sendable { case chats, friends, moments, me, search }

    public enum Sheet: Identifiable, Hashable, Sendable {
        case addFriend
        case invite(String)
        case addDevice(String)
        case newGroup
        case newMoment

        public var id: Self { self }
    }

    public var tab: Tab = .chats
    public var conversation: String?
    public var friend: String?
    public var sheet: Sheet?
    public var search = ""

    public init() {}

    public func open(_ url: URL) {
        switch url.host() {
        case "friend": sheet = .invite(url.absoluteString)
        case "link": sheet = .addDevice(url.absoluteString)
        default: break
        }
    }

    public func showChat(_ conversation: String) {
        tab = .chats
        self.conversation = conversation
    }

    public func showFriend(_ person: String) {
        tab = .friends
        friend = person
    }
}
