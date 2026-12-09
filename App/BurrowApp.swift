import SwiftUI
import BurrowUI

@main
struct BurrowApp: App {
    @StateObject private var circle = FriendsCircle()
    @State private var notifier = Notifier()

    var body: some Scene {
        WindowGroup {
            BurrowScene(opening: notifier.opened)
                .environmentObject(circle)
                .task { notifier.start(circle) }
                .onChange(of: circle.unreadMessages, initial: true) { _, count in notifier.setBadge(count) }
                .onChange(of: circle.ready, initial: true) { _, ready in if ready { notifier.askPermission() } }
        }
        .commands { BurrowCommands() }

        WindowGroup("Chat", for: String.self) { $conversation in
            if let conversation {
                ChatWindow(conversation: conversation)
                    .environmentObject(circle)
            }
        }

        #if os(macOS)
        Settings {
            SettingsWindow()
                .environmentObject(circle)
        }
        #endif
    }
}
