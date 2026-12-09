import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import BurrowModel

struct Draft: Equatable {
    var text = ""
    var files: [URL] = []
    var editing: ChatMessage?
    var replying: ChatMessage?

    static let filesPerMessage = 16

    var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && files.isEmpty }

    mutating func add(_ urls: [URL]) {
        let room = Self.filesPerMessage - files.count
        files += urls.prefix(max(0, room))
        Staging.remove(Array(urls.dropFirst(max(0, room))))
    }

    mutating func edit(_ message: ChatMessage) {
        Staging.remove(files)
        self = Draft(text: message.text, editing: message)
    }

    mutating func reply(to message: ChatMessage) {
        editing = nil
        replying = message
    }
}

struct Composer: View {
    @EnvironmentObject private var circle: FriendsCircle
    var conversation: String
    @Binding var draft: Draft

    @State private var photos: [PhotosPickerItem] = []
    @State private var pickingPhotos = false
    @State private var importing = false
    @State private var sending = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 8) {
            if let editing = draft.editing {
                banner("Editing", detail: editing.text) {
                    draft = Draft()
                }
            } else if let replying = draft.replying {
                banner("Replying to \(replying.mine ? String(localized: "yourself") : circle.displayName(of: replying.author))",
                       detail: FriendsCircle.preview(text: replying.text, attachments: replying.attachments.map(\.mime))) {
                    draft.replying = nil
                }
            }
            if !draft.files.isEmpty {
                ScrollView(.horizontal) {
                    HStack {
                        ForEach(draft.files, id: \.self) { file in
                            PendingFile(url: file) {
                                Staging.remove([file])
                                draft.files.removeAll { $0 == file }
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
            HStack(alignment: .bottom, spacing: 10) {
                if draft.editing == nil {
                    Menu {
                        Button("Photos and Videos", systemImage: "photo.on.rectangle") { pickingPhotos = true }
                        Button("Files", systemImage: "folder") { importing = true }
                    } label: {
                        Image(systemName: "plus").font(.title3).frame(width: 36, height: 36)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel("Attach")
                }
                TextField("Message", text: $draft.text, axis: .vertical)
                    .lineLimit(1...8)
                    .accessibilityIdentifier("composer")
                    .textFieldStyle(.plain)
                    .focused($focused)
                    .onSubmit(send)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .glassEffect(.regular, in: .rect(cornerRadius: 20))
                Button(action: send) {
                    Image(systemName: draft.editing == nil ? "arrow.up" : "checkmark")
                        .font(.title3.bold())
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .disabled(draft.isEmpty || sending)
                .keyboardShortcut(.return, modifiers: .command)
                .accessibilityLabel(draft.editing == nil ? "Send" : "Save")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .photosPicker(isPresented: $pickingPhotos, selection: $photos, maxSelectionCount: Draft.filesPerMessage,
                      matching: .any(of: [.images, .videos]))
        .onChange(of: photos) { _, items in
            guard !items.isEmpty else { return }
            photos = []
            Task {
                var urls: [URL] = []
                for item in items {
                    if let picked = try? await item.loadTransferable(type: PickedFile.self) { urls.append(picked.url) }
                }
                draft.add(urls)
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { draft.add(urls.compactMap { try? Staging.copy($0) }) }
        }
        .onChange(of: draft.editing) { _, editing in if editing != nil { focused = true } }
        .onChange(of: draft.replying) { _, replying in if replying != nil { focused = true } }
    }

    private func banner(_ title: LocalizedStringKey, detail: String, cancel: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption.bold()).foregroundStyle(.tint)
                Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Button("Cancel", systemImage: "xmark.circle.fill", action: cancel)
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 6)
    }

    private func send() {
        guard !draft.isEmpty, !sending else { return }
        let sent = draft
        draft = Draft()
        sending = true
        Task {
            defer { sending = false }
            if let editing = sent.editing {
                if await !circle.edit(editing, to: sent.text, in: conversation) { draft = sent }
            } else if sent.files.isEmpty {
                if await circle.send(sent.text, to: conversation, replyTo: sent.replying?.id) == nil { draft = sent }
            } else if await circle.send(files: sent.files, caption: sent.text, to: conversation, replyTo: sent.replying?.id) != nil {
                Staging.remove(sent.files)
            } else {
                draft = sent
            }
        }
    }
}

private struct PendingFile: View {
    var url: URL
    var remove: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let image = PlatformImage.load(url, side: 160) {
                    image.resizable().scaledToFill()
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "doc").font(.title2)
                        Text(url.lastPathComponent).font(.caption2).lineLimit(2).multilineTextAlignment(.center)
                    }
                    .padding(6)
                }
            }
            .frame(width: 72, height: 72)
            .background(.fill.tertiary)
            .clipShape(.rect(cornerRadius: 12))
            Button("Remove", systemImage: "xmark.circle.fill", action: remove)
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.white, .black.opacity(0.6))
                .padding(3)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(url.lastPathComponent)
    }
}
