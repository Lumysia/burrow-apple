import SwiftUI

struct SyncView: View {
    @EnvironmentObject private var circle: FriendsCircle
    var joining: FriendsCircle.Joining
    @State private var unreachable = false

    static let firstAnswer: Duration = .seconds(30)
    static let settled: Duration = .seconds(8)

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: unreachable ? "wifi.exclamationmark" : "arrow.triangle.2.circlepath")
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .symbolEffect(.rotate, isActive: !unreachable)
                .accessibilityHidden(true)
            Text(unreachable ? "Your other devices aren't reachable" : "Syncing from your other devices")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            if unreachable {
                Text("Your chats arrive as soon as one of your other devices is online. You can start using Burrow now.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            } else {
                if let sync = circle.historySync {
                    ProgressView(value: sync.fraction)
                        .frame(maxWidth: 320)
                    Text("\(sync.received) of \(sync.expected) messages")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                } else {
                    ProgressView()
                        .controlSize(.large)
                    Text("\(joining.received) messages in \(joining.conversations.count) chats so far")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                }
            }
            Spacer()
            Group {
                if unreachable {
                    Button("Continue") { circle.joining = nil }.buttonStyle(.glassProminent)
                } else {
                    Button("Continue Without Waiting") { circle.joining = nil }.buttonStyle(.glass)
                }
            }
            .controlSize(.large)
        }
        .frame(maxWidth: 480)
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onChange(of: circle.historySync == nil) { _, finished in
            if finished && joining.received > 0 { circle.joining = nil }
        }
        .task(id: joining) {
            let heard = joining.received > 0 || joining.heard
            try? await Task.sleep(for: heard ? Self.settled : Self.firstAnswer)
            guard !Task.isCancelled else { return }
            if heard { circle.joining = nil } else { withAnimation { unreachable = true } }
        }
    }
}
