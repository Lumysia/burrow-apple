import SwiftUI
import BurrowModel

extension FocusedValues {
    @Entry var router: Router?
}

public struct BurrowScene: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.scenePhase) private var phase
    @State private var router = Router()
    var opening: String?

    public init(opening: String? = nil) {
        self.opening = opening
    }

    public var body: some View {
        RootView()
            .environment(router)
            .focusedSceneValue(\.router, router)
            .onChange(of: opening, initial: true) { _, conversation in
                if let conversation { router.showChat(conversation) }
            }
            .onChange(of: phase, initial: true) { _, phase in circle.active = phase == .active }
    }
}

public struct ChatWindow: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var router = Router()
    var conversation: String

    public init(conversation: String) {
        self.conversation = conversation
    }

    public var body: some View {
        NavigationStack {
            if circle.ready {
                ChatView(conversation: conversation)
            } else {
                ProgressView()
            }
        }
        .environment(router)
        .focusedSceneValue(\.router, router)
        .frame(minWidth: 360, minHeight: 420)
        .task { await circle.open() }
    }
}

public struct BurrowCommands: Commands {
    @FocusedValue(\.router) private var router

    public init() {}

    public var body: some Commands {
        CommandGroup(after: .newItem) {
            Button("New Group") { router?.sheet = .newGroup }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(router == nil)
            Button("Add Friend") { router?.sheet = .addFriend }
                .keyboardShortcut("f", modifiers: [.command, .shift])
                .disabled(router == nil)
            Button("New Moment") { router?.sheet = .newMoment }
                .keyboardShortcut("m", modifiers: [.command, .shift])
                .disabled(router == nil)
        }
        CommandGroup(after: .textEditing) {
            Button("Search") { router?.tab = .search }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(router == nil)
        }
        CommandMenu("Go") {
            Button("Chats") { router?.tab = .chats }.keyboardShortcut("1", modifiers: .command)
            Button("Friends") { router?.tab = .friends }.keyboardShortcut("2", modifiers: .command)
            Button("Moments") { router?.tab = .moments }.keyboardShortcut("3", modifiers: .command)
            Button("Me") { router?.tab = .me }.keyboardShortcut("4", modifiers: .command)
        }
    }
}

public struct SettingsWindow: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var router = Router()

    public init() {}

    public var body: some View {
        NavigationStack {
            Form {
                if circle.ready {
                    VisibilitySection()
                    SettingsSections()
                } else {
                    Text("Set up Burrow in its main window first.")
                }
            }
            .formStyle(.grouped)
        }
        .environment(router)
        .frame(minWidth: 460, minHeight: 420)
    }
}
