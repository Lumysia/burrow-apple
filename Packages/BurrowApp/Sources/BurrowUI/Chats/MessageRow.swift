import SwiftUI
import BurrowModel

struct MessageRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    var message: ChatMessage
    var conversation: String
    var showsAuthor: Bool
    @Binding var draft: Draft

    @State private var unsending = false

    private var readers: [String] { message.mine ? circle.readers(of: message, in: conversation) : [] }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.mine { Spacer(minLength: 48) }
            if !message.mine, circle.group(conversation) != nil {
                AvatarView(person: circle.person(message.author), size: 28)
                    .opacity(showsAuthor ? 1 : 0)
            }
            VStack(alignment: message.mine ? .trailing : .leading, spacing: 4) {
                if showsAuthor {
                    Text(circle.displayName(of: message.author)).font(.caption.bold()).foregroundStyle(.secondary)
                }
                bubble
                footer
            }
            if !message.mine { Spacer(minLength: 48) }
        }
        .contextMenu { menu }
        .confirmationDialog("Unsend this message?", isPresented: $unsending, titleVisibility: .visible) {
            Button("Unsend", role: .destructive) { Task { await circle.deleteForEveryone(message, in: conversation) } }
        } message: {
            Text("It disappears for everyone in the conversation. Anyone who already got it may have kept a copy.")
        }
    }

    @ViewBuilder private var bubble: some View {
        if message.retracted {
            Text("This message was deleted")
                .italic()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14).padding(.vertical, 9)
                .background(.fill.tertiary, in: .rect(cornerRadius: 18))
        } else {
            VStack(alignment: message.mine ? .trailing : .leading, spacing: 6) {
                if let reply = message.replyTo {
                    ReplyQuote(id: reply, conversation: conversation)
                }
                ForEach(message.attachments) { attachment in
                    AttachmentView(attachment: attachment, from: message.author, mine: message.mine)
                }
                if !message.text.isEmpty {
                    Text(message.text)
                        .textSelection(.enabled)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .foregroundStyle(message.mine ? Color.white : Color.primary)
                        .background(message.mine ? AnyShapeStyle(.tint) : AnyShapeStyle(.fill.secondary), in: .rect(cornerRadius: 18))
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 4) {
            if message.edited != nil { Text("Edited") }
            Text(message.sent, format: .dateTime.hour().minute())
            if message.mine && !message.retracted && !circle.isSavedMessages(conversation) {
                if !readers.isEmpty {
                    Image(systemName: "eye").accessibilityLabel(readLabel)
                    if circle.group(conversation) != nil { Text("\(readers.count)") }
                } else {
                    Image(systemName: message.delivery.symbol).accessibilityLabel(deliveryLabel)
                }
            }
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .help(readers.isEmpty ? deliveryLabel : readLabel)
    }

    private var deliveryLabel: String {
        switch message.delivery {
        case .waiting: String(localized: "Waiting to be delivered")
        case .held: String(localized: "Held for delivery")
        case .delivered: String(localized: "Delivered")
        }
    }

    private var readLabel: String {
        if circle.group(conversation) == nil { return String(localized: "Read") }
        return String(localized: "Read by \(readers.map(circle.displayName(of:)).formatted(.list(type: .and)))")
    }

    @ViewBuilder private var menu: some View {
        if !message.retracted {
            Button("Reply", systemImage: "arrowshape.turn.up.left") { draft.reply(to: message) }
            if !message.text.isEmpty {
                Button("Copy", systemImage: "doc.on.doc") { Pasteboard.copy(message.text) }
            }
            if message.canChange && !message.text.isEmpty {
                Button("Edit", systemImage: "pencil") { draft.edit(message) }
            }
            if message.canChange {
                Button("Unsend", systemImage: "arrow.uturn.backward", role: .destructive) { unsending = true }
            }
        }
        Button("Delete for Me", systemImage: "trash", role: .destructive) {
            Task { await circle.deleteForMe([message], in: conversation) }
        }
    }
}

struct ReplyQuote: View {
    @EnvironmentObject private var circle: FriendsCircle
    var id: String
    var conversation: String

    var body: some View {
        let original = circle.messages(with: conversation).first { $0.id == id }
        HStack(spacing: 8) {
            Capsule().fill(.tint).frame(width: 3)
            VStack(alignment: .leading, spacing: 1) {
                if let original {
                    Text(original.mine ? String(localized: "You") : circle.displayName(of: original.author)).font(.caption.bold())
                    Text(original.retracted ? String(localized: "Message deleted")
                         : FriendsCircle.preview(text: original.text, attachments: original.attachments.map(\.mime)))
                        .font(.caption).lineLimit(2)
                } else {
                    Text("An earlier message").font(.caption).italic()
                }
            }
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.fill.quaternary, in: .rect(cornerRadius: 12))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}
