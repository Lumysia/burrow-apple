import SwiftUI
import PhotosUI
import BurrowModel

struct NewMomentView: View {
    enum Audience: Hashable { case everyone, chosen, group(String) }

    enum Mode {
        case moment
        case comment(on: Moment, replyingTo: Moment.Comment?)
    }

    var mode = Mode.moment
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var files: [URL] = []
    @State private var photos: [PhotosPickerItem] = []
    @State private var audience = Audience.everyone
    @State private var chosen: Set<String> = []
    @State private var posting = false
    @FocusState private var focused: Bool

    private var groups: [ChatGroup] { circle.groups.filter { $0.role != nil } }

    var body: some View {
        NavigationStack {
            Form {
                if case .comment(let moment, let comment) = mode {
                    Section { CommentContext(moment: moment, comment: comment) }
                }
                Section {
                    TextField(placeholder, text: $text, axis: .vertical)
                        .lineLimit(3...12)
                        .focused($focused)
                    if case .moment = mode {
                        PhotosPicker(selection: $photos, maxSelectionCount: Draft.filesPerMessage - files.count, matching: .any(of: [.images, .videos])) {
                        Label("Add Photos", systemImage: "photo.on.rectangle")
                    }
                    if !files.isEmpty {
                        ScrollView(.horizontal) {
                            HStack {
                                ForEach(files, id: \.self) { file in
                                    (PlatformImage.load(file, side: 200) ?? Image(systemName: "doc"))
                                        .resizable().scaledToFill()
                                        .frame(width: 72, height: 72)
                                        .clipShape(.rect(cornerRadius: 10))
                                        .overlay(alignment: .topTrailing) {
                                            Button("Remove", systemImage: "xmark.circle.fill") {
                                                Staging.remove([file])
                                                files.removeAll { $0 == file }
                                            }
                                            .labelStyle(.iconOnly)
                                            .buttonStyle(.plain)
                                            .foregroundStyle(.white, .black.opacity(0.6))
                                            .padding(3)
                                        }
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    }
                }
                if case .moment = mode {
                Section {
                    Picker("Who sees it", selection: $audience) {
                        Text("All Friends").tag(Audience.everyone)
                        Text("Chosen Friends").tag(Audience.chosen)
                        ForEach(groups) { Text($0.name).tag(Audience.group($0.id)) }
                    }
                    if audience == .chosen {
                        ForEach(circle.list.sortedFriends) { friend in
                            Toggle(isOn: Binding(get: { chosen.contains(friend.id) }, set: { on in
                                if on { chosen.insert(friend.id) } else { chosen.remove(friend.id) }
                            })) {
                                Label { Text(friend.displayName) } icon: { AvatarView(person: friend, size: 26) }
                            }
                        }
                    }
                } footer: {
                    Text("Friends see each other's comments and likes only when they know each other.")
                }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(title)
            .onAppear {
                if case .comment(_, let comment?) = mode, text.isEmpty, comment.by != circle.me?.id {
                    text = "@\(circle.displayName(of: comment.by)) "
                }
                focused = true
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        Staging.remove(files)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post", action: post).disabled(!canPost)
                }
            }
            .onChange(of: photos) { _, items in
                guard !items.isEmpty else { return }
                photos = []
                Task {
                    for item in items {
                        if let picked = try? await item.loadTransferable(type: PickedFile.self) { files.append(picked.url) }
                    }
                }
            }
        }
        .presentationSizing(.form)
        .interactiveDismissDisabled(posting)
    }

    private var title: LocalizedStringKey {
        switch mode {
        case .moment: "New Moment"
        case .comment(_, nil): "Comment"
        case .comment(_, .some): "Reply"
        }
    }

    private var placeholder: LocalizedStringKey {
        if case .moment = mode { "What's happening?" } else { "Add a comment" }
    }

    private var target: MomentAudience? {
        switch audience {
        case .everyone: circle.list.friends.isEmpty ? nil : .friends(circle.list.friends.map(\.id))
        case .chosen: chosen.isEmpty ? nil : .friends(Array(chosen))
        case .group(let id): .group(id)
        }
    }

    private var canPost: Bool {
        let written = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if case .comment = mode { return !posting && written }
        return !posting && target != nil && (written || !files.isEmpty)
    }

    private func post() {
        if case .comment(let moment, _) = mode {
            posting = true
            Task {
                await circle.comment(on: moment, text.trimmingCharacters(in: .whitespacesAndNewlines))
                dismiss()
            }
            return
        }
        guard let target else { return }
        posting = true
        Task {
            if await circle.postMoment(text, files: files, to: target) != nil {
                Staging.remove(files)
                dismiss()
            }
            posting = false
        }
    }
}

private struct CommentContext: View {
    @EnvironmentObject private var circle: FriendsCircle
    var moment: Moment
    var comment: Moment.Comment?

    var body: some View {
        let author = comment?.by ?? moment.owner
        let line = comment?.text ?? moment.text
        HStack(alignment: .top, spacing: 10) {
            AvatarView(person: author == circle.me?.id ? circle.me : circle.person(author), size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(author == circle.me?.id ? String(localized: "You") : circle.displayName(of: author)).font(.subheadline.bold())
                Text(line.isEmpty ? String(localized: "Photo") : line)
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
