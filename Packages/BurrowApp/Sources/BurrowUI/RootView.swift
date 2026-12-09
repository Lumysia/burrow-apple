import SwiftUI
import BurrowModel

public struct RootView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router

    public init() {}

    public var body: some View {
        content
            .sheet(isPresented: phraseShown) {
                if let phrase = circle.recoveryPhrase {
                    RecoveryPhraseView(phrase: phrase) { circle.dismissRecoveryPhrase() }
                }
            }
            .task { await circle.open() }
            .onOpenURL { router.open($0) }
    }

    @ViewBuilder private var content: some View {
        switch circle.phase {
        case .ready:
            if let joining = circle.joining { SyncView(joining: joining) } else { MainView() }
        case .needsSetup: WelcomeView()
        case .removed: RemovedView()
        case .failed(let reason): FailedView(reason: reason)
        case .closed, .opening: ProgressView().controlSize(.large)
        }
    }

    private var phraseShown: Binding<Bool> {
        Binding(get: { circle.recoveryPhrase != nil }, set: { if !$0 { circle.dismissRecoveryPhrase() } })
    }
}

struct RemovedView: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        ContentUnavailableView {
            Label("This device was removed", systemImage: "iphone.slash")
        } description: {
            Text("Another of your devices removed this one. Forget it here to start again, link it again or recover.")
        } actions: {
            Button("Forget This Device", role: .destructive) { Task { await circle.forget() } }
                .buttonStyle(.borderedProminent)
        }
    }
}

struct FailedView: View {
    @EnvironmentObject private var circle: FriendsCircle
    var reason: String

    var body: some View {
        ContentUnavailableView {
            Label("Burrow could not start", systemImage: "exclamationmark.triangle")
        } description: {
            Text(reason).textSelection(.enabled)
        } actions: {
            Button("Try Again") { Task { await circle.open() } }
                .buttonStyle(.borderedProminent)
        }
    }
}
