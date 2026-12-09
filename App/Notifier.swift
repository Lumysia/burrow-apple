import Foundation
import Observation
import UserNotifications
import BurrowUI

@Observable
@MainActor
final class Notifier: NSObject, Alerting, UNUserNotificationCenterDelegate {
    private(set) var opened: String?
    @ObservationIgnored private weak var circle: FriendsCircle?
    @ObservationIgnored private let center = UNUserNotificationCenter.current()

    private static let messageCategory = "message"
    private static let replyAction = "reply"

    func start(_ circle: FriendsCircle) {
        guard self.circle == nil else { return }
        self.circle = circle
        circle.alerting = self
        center.delegate = self
        let reply = UNTextInputNotificationAction(identifier: Self.replyAction, title: String(localized: "Reply"), options: [],
                                                  textInputButtonTitle: String(localized: "Send"), textInputPlaceholder: String(localized: "Message"))
        center.setNotificationCategories([UNNotificationCategory(identifier: Self.messageCategory, actions: [reply], intentIdentifiers: [])])
    }

    func askPermission() {
        Task { _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge]) }
    }

    func post(_ alert: CircleAlert) {
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.body
        content.sound = .default
        if let conversation = alert.conversation {
            content.threadIdentifier = conversation
            content.userInfo = ["conversation": conversation]
        }
        if alert.kind == .message { content.categoryIdentifier = Self.messageCategory }
        center.add(UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil))
    }

    func setBadge(_ count: Int) {
        center.setBadgeCount(count)
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        guard let conversation = response.notification.request.content.userInfo["conversation"] as? String else { return }
        let reply = (response as? UNTextInputNotificationResponse)?.userText
        await handle(conversation: conversation, reply: reply)
    }

    private func handle(conversation: String, reply: String?) async {
        guard let circle else { return }
        if let reply {
            await circle.open()
            await circle.send(reply, to: conversation)
            return
        }
        if opened == conversation {
            opened = nil
            await Task.yield()
        }
        opened = conversation
    }
}
