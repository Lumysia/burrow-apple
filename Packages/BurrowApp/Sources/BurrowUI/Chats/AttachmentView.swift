import SwiftUI
import QuickLook
import BurrowModel

struct AttachmentView: View {
    @EnvironmentObject private var circle: FriendsCircle
    var attachment: ChatAttachment
    var from: String
    var mine: Bool

    @State private var preview: URL?

    private var local: URL? {
        let url = circle.localFile(for: attachment)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private var fetchesItself: Bool { attachment.isImage && attachment.size <= FriendsCircle.chatPictureLimit }

    var body: some View {
        Group {
            if let local, attachment.isImage, let image = PlatformImage.load(local, side: 900) {
                image.resizable().scaledToFit()
                    .frame(maxWidth: 280, maxHeight: 320)
                    .clipShape(.rect(cornerRadius: 16))
                    .onTapGesture { preview = local }
                    .draggable(local)
                    .accessibilityLabel(Text("Photo \(attachment.name)"))
            } else {
                fileCard
            }
        }
        .contextMenu {
            if let local {
                ShareLink(item: local) { Label("Share", systemImage: "square.and.arrow.up") }
                Button("Open", systemImage: "eye") { preview = local }
            }
            if circle.chatTransfers[attachment.id] != nil {
                Button("Stop Download", systemImage: "xmark", role: .destructive) { circle.cancelDownload(attachment) }
            }
        }
        .quickLookPreview($preview)
        .task(id: attachment.id) {
            if local == nil, fetchesItself { _ = await circle.file(for: attachment, in: from) }
        }
    }

    private var fileCard: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .frame(width: 32)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(attachment.name).font(.subheadline.bold()).lineLimit(2)
                Text(status).font(.caption).foregroundStyle(.secondary)
                if let transfer = circle.chatTransfers[attachment.id], transfer.state == .running {
                    ProgressView(value: transfer.fraction).frame(width: 140)
                }
            }
            Spacer(minLength: 0)
            action
        }
        .padding(12)
        .frame(maxWidth: 300)
        .background(.fill.tertiary, in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .draggable(file: local)
    }

    @ViewBuilder private var action: some View {
        if let local {
            Button("Open", systemImage: "eye") { preview = local }.labelStyle(.iconOnly)
        } else if let transfer = circle.chatTransfers[attachment.id], transfer.state == .running {
            Button("Stop", systemImage: "stop.circle") { circle.cancelDownload(attachment) }.labelStyle(.iconOnly)
        } else {
            Button("Download", systemImage: "arrow.down.circle") { circle.download(attachment, from: from) }.labelStyle(.iconOnly)
        }
    }

    private var symbol: String {
        if attachment.isImage { return "photo" }
        if attachment.isVideo { return "film" }
        if attachment.isAudio { return "waveform" }
        if attachment.isPDF { return "doc.richtext" }
        return "doc"
    }

    private var status: String {
        let size = attachment.size.formatted(.byteCount(style: .file))
        switch circle.chatTransfers[attachment.id]?.state {
        case .running?: return String(localized: "Downloading, \(size)")
        case .paused?: return String(localized: "Paused until the sender is back, \(size)")
        case .failed(let reason)?: return reason
        case nil: return size
        }
    }
}

extension View {
    @ViewBuilder func draggable(file: URL?) -> some View {
        if let file { draggable(file) } else { self }
    }
}
