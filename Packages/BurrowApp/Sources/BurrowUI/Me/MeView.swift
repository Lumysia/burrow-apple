import SwiftUI
import BurrowKit
import BurrowModel

struct MeView: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NavigationLink {
                        ProfileEditor()
                    } label: {
                        HStack(spacing: 14) {
                            AvatarView(person: circle.me, size: 64)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(circle.name).font(.title2.bold())
                                Text(circle.me?.friendCode ?? "").font(.caption.monospaced()).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                VisibilitySection()
                SettingsSections()
                OwnCodeSection()
            }
            .formStyle(.grouped)
            .navigationTitle("Me")
        }
    }
}

struct VisibilitySection: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        Section {
            Toggle("Show Me as Online", isOn: Binding(get: { !circle.hidden }, set: { circle.setHidden(!$0) }))
        } footer: {
            Text("When this is off, friends see you as offline on all your devices. Your own devices still see each other, and messages still arrive.")
        }
    }
}

struct SettingsSections: View {
    @EnvironmentObject private var circle: FriendsCircle

    var body: some View {
        Section {
            NavigationLink { DevicesView() } label: {
                Label("Devices", systemImage: "laptopcomputer.and.iphone")
                    .badge(circle.devices.count)
            }
            NavigationLink { NotificationsView() } label: { Label("Notifications", systemImage: "bell.badge") }
            NavigationLink { PrivacyView() } label: { Label("Privacy", systemImage: "hand.raised") }
            NavigationLink { NetworkView() } label: { Label("Network", systemImage: "network") }
            NavigationLink { StorageView() } label: { Label("Storage", systemImage: "internaldrive") }
            NavigationLink { AboutView() } label: { Label("About", systemImage: "info.circle") }
        }
    }
}

struct AboutView: View {
    var body: some View {
        Form {
            Section {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                LabeledContent("Burrow", value: BurrowInfo.version)
            }
            Section {
                Text("Burrow connects your devices and your friends' devices directly, through relays only when a direct path is not possible. Nothing about you is kept on a server.")
                Link("Source Code", destination: URL(string: "https://github.com/Lumysia/burrow-apple")!)
            } footer: {
                Text("AGPL-3.0-or-later")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("About")
    }
}

enum BurrowInfo {
    static var version: String {
        Bundle(identifier: "io.github.lumysia.burrow")?.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}
