import SwiftUI
import BurrowModel

struct MomentsView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @AppStorage(MomentsView.seenKey) private var seen: Double = 0

    static let seenKey = "moments.seen"

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    ForEach(circle.moments) { moment in
                        MomentCard(moment: moment)
                    }
                    if circle.momentsHaveEarlier {
                        Button("Earlier Moments") { Task { await circle.loadEarlierMoments() } }
                            .buttonStyle(.bordered)
                    }
                }
                .frame(maxWidth: 640)
                .padding()
                .frame(maxWidth: .infinity)
            }
            .overlay {
                if circle.moments.isEmpty {
                    ContentUnavailableView {
                        Label("No Moments Yet", systemImage: "sparkles")
                    } description: {
                        Text("Share a photo or a thought with your friends. Moments stay for 30 days.")
                    } actions: {
                        Button("New Moment") { router.sheet = .newMoment }.buttonStyle(.borderedProminent)
                    }
                }
            }
            .navigationTitle("Moments")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("New Moment", systemImage: "plus") { router.sheet = .newMoment }
                }
            }
            .refreshable { await circle.loadMoments() }
            .onAppear { seen = Date().timeIntervalSince1970 }
            .onChange(of: circle.moments.first?.id) { seen = Date().timeIntervalSince1970 }
        }
    }
}

extension FriendsCircle {
    func newMoments(since seen: Double) -> Int {
        moments.filter { !$0.mine && $0.sent.timeIntervalSince1970 > seen }.count
    }
}

struct MomentCard: View {
    @EnvironmentObject private var circle: FriendsCircle
    var moment: Moment
    @State private var comment = ""
    @State private var commenting = false
    @State private var deleting = false
    @FocusState private var focused: Bool

    private var owner: Person? { moment.mine ? circle.me : circle.person(moment.owner) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                AvatarView(person: owner, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(moment.mine ? String(localized: "You") : circle.displayName(of: moment.owner)).font(.headline)
                    HStack(spacing: 4) {
                        Text(moment.sent, format: .relative(presentation: .named))
                        if let group = moment.group.flatMap({ circle.group($0) }) {
                            Text("·")
                            Label(group.name, systemImage: "person.3").labelStyle(.titleAndIcon)
                        }
                    }
                    .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                if moment.mine {
                    Menu("More", systemImage: "ellipsis") {
                        Button("Delete Moment", systemImage: "trash", role: .destructive) { deleting = true }
                    }
                    .labelStyle(.iconOnly)
                    .menuStyle(.button)
                    .buttonStyle(.borderless)
                }
            }
            if !moment.text.isEmpty {
                Text(moment.text).textSelection(.enabled)
            }
            if !moment.attachments.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 6)], spacing: 6) {
                    ForEach(moment.attachments) { attachment in
                        AttachmentView(attachment: attachment, from: moment.owner, mine: moment.mine)
                    }
                }
            }
            HStack(spacing: 18) {
                let liked = moment.liked(by: circle.me?.id)
                Button {
                    Task { await circle.like(moment, !liked) }
                } label: {
                    Label("\(moment.likes.count)", systemImage: liked ? "heart.fill" : "heart")
                        .foregroundStyle(liked ? AnyShapeStyle(.pink) : AnyShapeStyle(.secondary))
                }
                .accessibilityLabel(liked ? "Unlike" : "Like")
                Button {
                    commenting.toggle()
                    focused = commenting
                } label: {
                    Label("\(moment.comments.count)", systemImage: "bubble.left").foregroundStyle(.secondary)
                }
                .accessibilityLabel("Comment")
                if !moment.likes.isEmpty {
                    Text(moment.likes.map(name).formatted(.list(type: .and)))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            .buttonStyle(.borderless)
            if !moment.comments.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(moment.comments, id: \.self) { comment in
                        (Text(name(comment.by)).bold() + Text("  ") + Text(comment.text))
                            .font(.callout)
                            .textSelection(.enabled)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.fill.quaternary, in: .rect(cornerRadius: 12))
            }
            if commenting {
                HStack {
                    TextField("Add a comment", text: $comment)
                        .textFieldStyle(.roundedBorder)
                        .focused($focused)
                        .onSubmit(send)
                    Button("Send", systemImage: "arrow.up.circle.fill", action: send)
                        .labelStyle(.iconOnly)
                        .font(.title2)
                        .disabled(comment.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .padding(16)
        .background(.background.secondary, in: .rect(cornerRadius: 22))
        .confirmationDialog("Delete this moment?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete Moment", role: .destructive) { Task { await circle.deleteMoment(moment) } }
        }
    }

    private func name(_ id: String) -> String {
        id == circle.me?.id ? String(localized: "You") : circle.displayName(of: id)
    }

    private func send() {
        let text = comment
        comment = ""
        commenting = false
        Task { await circle.comment(on: moment, text) }
    }
}
