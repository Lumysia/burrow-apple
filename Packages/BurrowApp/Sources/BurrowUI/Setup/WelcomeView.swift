import SwiftUI
import BurrowModel

struct WelcomeView: View {
    enum Step: Hashable { case create, link, recover }

    @EnvironmentObject private var circle: FriendsCircle
    @State private var path: [Step] = []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 28) {
                    VStack(spacing: 10) {
                        Text("🦔").font(.system(size: 72)).accessibilityHidden(true)
                        Text("Burrow").font(.largeTitle.bold())
                        Text("Your friends, your messages and your moments, passed from device to device with no server in between.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    VStack(spacing: 12) {
                        choice(.create, "Create a New Identity", "person.badge.plus", "Start fresh on this device.")
                        choice(.link, "Link to My Other Device", "iphone.and.arrow.forward", "You already use Burrow somewhere else.")
                        choice(.recover, "Recover with My Phrase", "key", "Bring back an identity with its 24 words.")
                    }
                }
                .frame(maxWidth: 520)
                .padding(24)
                .frame(maxWidth: .infinity)
            }
            .navigationDestination(for: Step.self) { step in
                switch step {
                case .create: CreateView()
                case .link: LinkThisDeviceView()
                case .recover: RecoverView()
                }
            }
        }
    }

    private func choice(_ step: Step, _ title: LocalizedStringKey, _ symbol: String, _ detail: LocalizedStringKey) -> some View {
        Button { path.append(step) } label: {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title2)
                    .frame(width: 36)
                    .foregroundStyle(.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").foregroundStyle(.tertiary)
            }
            .padding(16)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityHint(detail)
        .accessibilityAddTraits(.isButton)
    }
}

struct CreateView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var name = ""

    var body: some View {
        Form {
            Section {
                TextField("Your name", text: $name)
                    .onSubmit(create)
            } footer: {
                Text("Friends see this name. You can change it, your picture and your colour later.")
            }
            Section {
                Button(action: create) {
                    if circle.busy { ProgressView() } else { Text("Create My Identity") }
                }
                .disabled(circle.busy)
            } footer: {
                if let notice = circle.notice { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("New Identity")
    }

    private func create() {
        Task { await circle.create(name: name) }
    }
}

struct RecoverView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var phrase = ""

    private var words: Int { phrase.split(whereSeparator: \.isWhitespace).count }

    var body: some View {
        Form {
            Section {
                TextEditor(text: $phrase)
                    .frame(minHeight: 140)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .accessibilityLabel("Recovery phrase")
            } header: {
                Text("Recovery phrase")
            } footer: {
                Text("\(words) of 24 words. Friends find you again within 30 days of recovering.")
            }
            Section {
                Button {
                    Task { await circle.recover(phrase: phrase) }
                } label: {
                    if circle.busy { ProgressView() } else { Text("Recover") }
                }
                .disabled(words != 24 || circle.busy)
            } footer: {
                if let notice = circle.notice { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Recover")
    }
}
