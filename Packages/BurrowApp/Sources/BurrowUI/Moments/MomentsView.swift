import SwiftUI
import BurrowModel

struct MomentsView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @AppStorage(MomentsView.seenKey) private var seen: Double = 0

    static let seenKey = "moments.seen"

    var body: some View {
        NavigationStack {
            List {
                ForEach(circle.moments) { moment in
                    MomentCard(moment: moment)
                        .frame(maxWidth: 640)
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                if circle.momentsHaveEarlier {
                    Button("Earlier Moments") { Task { await circle.loadEarlierMoments() } }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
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
    @State private var composing: Composing?
    @State private var deleting = false

    private struct Composing: Identifiable {
        let id = UUID()
        var replyingTo: Moment.Comment?
    }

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
                    composing = Composing()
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
                        Button {
                            composing = Composing(replyingTo: comment)
                        } label: {
                            Text("\(Text(name(comment.by)).bold())  \(comment.text)")
                                .font(.callout)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Reply")
                        .contextMenu {
                            Button("Reply", systemImage: "arrowshape.turn.up.left") { composing = Composing(replyingTo: comment) }
                            Button("Copy", systemImage: "doc.on.doc") { Pasteboard.copy(comment.text) }
                        }
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.fill.quaternary, in: .rect(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(.background.secondary, in: .rect(cornerRadius: 22))
        .buttonStyle(.borderless)
        .contextMenu { actions }
        .swipeActions(edge: .leading) {
            Button("Comment", systemImage: "bubble.left") { composing = Composing() }.tint(.accentColor)
        }
        .swipeActions(edge: .trailing) {
            if moment.mine {
                Button("Delete", systemImage: "trash", role: .destructive) { deleting = true }
            }
        }
        .sheet(item: $composing) { composing in
            NewMomentView(mode: .comment(on: moment, replyingTo: composing.replyingTo))
        }
        .confirmationDialog("Delete this moment?", isPresented: $deleting, titleVisibility: .visible) {
            Button("Delete Moment", role: .destructive) { Task { await circle.deleteMoment(moment) } }
        }
    }

    @ViewBuilder private var actions: some View {
        Button("Comment", systemImage: "bubble.left") { composing = Composing() }
        if moment.mine {
            Button("Delete Moment", systemImage: "trash", role: .destructive) { deleting = true }
        }
    }

    private func name(_ id: String) -> String {
        id == circle.me?.id ? String(localized: "You") : circle.displayName(of: id)
    }
}
