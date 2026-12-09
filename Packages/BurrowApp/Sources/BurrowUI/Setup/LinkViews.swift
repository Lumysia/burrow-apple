import SwiftUI
import BurrowModel

struct LinkThisDeviceView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var name = FriendsCircle.appDeviceLabel
    @State private var started = false

    var body: some View {
        Form {
            if let linking = circle.linking {
                if linking.words.isEmpty {
                    OfferSection(linking: linking)
                } else {
                    LinkWordsSection(linking: linking)
                }
                Section {
                    Button("Cancel", role: .cancel) {
                        circle.cancelLink()
                        started = false
                    }
                }
            } else {
                Section {
                    TextField("Name of this device", text: $name)
                } footer: {
                    Text("Your devices show each other by this name.")
                }
                Section {
                    Button {
                        started = true
                        Task {
                            await circle.linkThisDevice(name: name)
                            started = false
                        }
                    } label: {
                        if started { ProgressView() } else { Text("Show Linking Code") }
                    }
                    .disabled(started)
                } footer: {
                    if let notice = circle.notice { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Link This Device")
    }
}

private struct OfferSection: View {
    var linking: Friends.Linking

    var body: some View {
        Section {
            if linking.code.isEmpty {
                HStack { ProgressView(); Text("Getting a code…") }
            } else {
                VStack(spacing: 16) {
                    if let qr = PlatformImage.qr(linking.link) {
                        qr.resizable().scaledToFit().frame(maxWidth: 220)
                            .accessibilityLabel("Linking code as a QR code")
                    }
                    Text(linking.code)
                        .font(.title2.monospaced().bold())
                        .textSelection(.enabled)
                        .accessibilityIdentifier("linking-code")
                    HStack {
                        Button("Copy Code", systemImage: "doc.on.doc") { Pasteboard.copy(linking.code) }
                        ShareLink(item: linking.link) { Label("Share Link", systemImage: "square.and.arrow.up") }
                    }
                    .buttonStyle(.bordered)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
        } header: {
            Text("On your other device")
        } footer: {
            Text("Open Burrow there, go to Me, Devices, Add a Device, and type this code, scan it or open the link. The code works for 10 minutes.")
        }
    }
}

struct LinkWordsSection: View {
    @EnvironmentObject private var circle: FriendsCircle
    var linking: Friends.Linking

    var body: some View {
        Section {
            Text(linking.words.joined(separator: "  ·  "))
                .font(.title3.bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .textSelection(.enabled)
            if linking.confirmed {
                HStack { ProgressView(); Text("Waiting for the other device…") }
            } else {
                Button("The Words Match") { circle.answerLink(true) }
                Button("They Are Different", role: .destructive) { circle.answerLink(false) }
            }
        } header: {
            Text("Compare the words")
        } footer: {
            Text("Both devices show four words. Go on only when they are the same on both.")
        }
    }
}
