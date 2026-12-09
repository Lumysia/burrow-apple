import SwiftUI
import BurrowModel

struct DevicesView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @State private var renaming: OwnDevice?
    @State private var label = ""
    @State private var removing: OwnDevice?
    @State private var forgetting = false

    var body: some View {
        Form {
            Section {
                ForEach(circle.devices) { device in
                    DeviceRow(device: device)
                        .contextMenu { menu(for: device) }
                        .swipeActions {
                            if circle.keeper && !device.this {
                                Button("Remove", systemImage: "trash", role: .destructive) { removing = device }
                            }
                            Button("Rename", systemImage: "pencil") { startRenaming(device) }
                        }
                }
            } footer: {
                if circle.keeper {
                    Text("This device is the keeper: it adds and removes your devices.")
                } else if let keeper = circle.devices.first(where: \.keeper) {
                    Text("Add or remove devices on \(keeper.label), your keeper.")
                }
            }
            if circle.keeper {
                Section {
                    Button("Add a Device", systemImage: "plus") { router.sheet = .addDevice("") }
                    NavigationLink("Restore the Recovery Key") { RestoreRootView() }
                } footer: {
                    Text("Restore the recovery key only if a handover to another keeper was cut short and this device says it lost its key.")
                }
            }
            Section {
                Button("Forget This Device", role: .destructive) { forgetting = true }
            } footer: {
                Text("Deletes your identity, friends and messages from this device only. Your other devices keep everything.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Devices")
        .alert("Rename Device", isPresented: renamingShown) {
            TextField("Name", text: $label)
            Button("Save") {
                if let renaming { Task { await circle.renameDevice(renaming.device, label: label) } }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Remove \(removing?.label ?? "")?", isPresented: removingShown, titleVisibility: .visible) {
            Button("Remove Device", role: .destructive) {
                if let removing { Task { await circle.removeDevice(removing.device) } }
            }
        } message: {
            Text("It stops receiving your messages and can't speak for you any more.")
        }
        .confirmationDialog("Forget this device?", isPresented: $forgetting, titleVisibility: .visible) {
            Button("Forget This Device", role: .destructive) { Task { await circle.forget() } }
        } message: {
            Text(circle.keeper && circle.devices.count > 1
                 ? "This device is your keeper. Hand the keeper role to another device first by adding it again as keeper, or remove the others."
                 : "Everything Burrow keeps on this device is deleted.")
        }
    }

    @ViewBuilder private func menu(for device: OwnDevice) -> some View {
        Button("Rename", systemImage: "pencil") { startRenaming(device) }
        Menu("Ring Colour", systemImage: "circle.circle") {
            ForEach(Look.ringColours, id: \.hex) { ring in
                Button {
                    Task { await circle.setRing(device, color: ring.hex) }
                } label: {
                    Label { Text(ring.name) } icon: {
                        Image(systemName: device.color == ring.hex ? "checkmark.circle.fill" : "circle.fill")
                            .foregroundStyle(Color(hex: ring.hex) ?? .gray)
                    }
                }
            }
        }
        if circle.keeper && !device.this {
            Button("Remove", systemImage: "trash", role: .destructive) { removing = device }
        }
    }

    private func startRenaming(_ device: OwnDevice) {
        label = device.label
        renaming = device
    }

    private var renamingShown: Binding<Bool> { Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } }) }
    private var removingShown: Binding<Bool> { Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }) }
}

struct DeviceRow: View {
    var device: OwnDevice

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .strokeBorder(Color(hex: device.color) ?? .secondary, lineWidth: 4)
                .frame(width: 28, height: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(device.label)
                    if device.this { Text("This device").font(.caption).foregroundStyle(.secondary) }
                    if device.keeper { Image(systemName: "key.fill").font(.caption).foregroundStyle(.orange).accessibilityLabel("Keeper") }
                }
                seen.font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var seen: Text {
        if device.this { return Text("Online") }
        switch Friends.seen(device) {
        case .now: return Text("Connected now")
        case .at(let date): return Text("Seen \(date, format: .relative(presentation: .named))")
        case .never: return Text("Not seen yet")
        }
    }
}

struct AddDeviceView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    @State var code: String
    @State private var label = ""
    @State private var asKeeper = false
    @State private var started = false

    var body: some View {
        NavigationStack {
            Form {
                if circle.justLinked {
                    Section {
                        Label("The device is linked.", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    }
                } else if let linking = circle.linking, !linking.words.isEmpty {
                    LinkWordsSection(linking: linking)
                } else {
                    Section {
                        TextField("Code or link from the new device", text: $code)
                            .font(.body.monospaced())
                            .autocorrectionDisabled()
                        Button("Paste", systemImage: "doc.on.clipboard") { code = Pasteboard.text ?? code }
                    } header: {
                        Text("Code")
                    } footer: {
                        Text("On the new device choose Link to My Other Device. It shows a code and a QR code.")
                    }
                    Section {
                        TextField("Name of the new device (optional)", text: $label)
                        Toggle("Make It the Keeper", isOn: $asKeeper)
                    } footer: {
                        Text("The keeper adds and removes devices and holds your recovery key. Hand it over when this device is going away.")
                    }
                    Section {
                        Button {
                            started = true
                            Task {
                                await circle.addDevice(code: code.trimmingCharacters(in: .whitespacesAndNewlines), label: label, asKeeper: asKeeper)
                                started = false
                            }
                        } label: {
                            if started { ProgressView() } else { Text("Link") }
                        }
                        .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty || started)
                    } footer: {
                        if let notice = circle.notice { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add a Device")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        if circle.linking != nil { circle.cancelLink() }
                        circle.justLinked = false
                        dismiss()
                    }
                }
            }
        }
        .presentationSizing(.form)
        .interactiveDismissDisabled(started)
    }
}

struct RestoreRootView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    @State private var phrase = ""

    var body: some View {
        Form {
            Section {
                TextEditor(text: $phrase)
                    .frame(minHeight: 120)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Recovery phrase")
            } footer: {
                Text("Type the 24 words you wrote down when you created your identity.")
            }
            Section {
                Button("Restore") {
                    Task {
                        await circle.restoreRoot(phrase: phrase)
                        if circle.notice == nil { dismiss() }
                    }
                }
                .disabled(phrase.split(whereSeparator: \.isWhitespace).count != 24)
            } footer: {
                if let notice = circle.notice { Text(NoticeError(notice).errorDescription ?? "").foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Recovery Key")
    }
}
