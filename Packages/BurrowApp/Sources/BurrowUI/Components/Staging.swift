import Foundation
import CoreTransferable
import UniformTypeIdentifiers

enum Staging {
    static let folder = FileManager.default.temporaryDirectory.appendingPathComponent("outgoing", isDirectory: true)

    static func copy(_ source: URL) throws -> URL {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let place = folder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        let target = place.appendingPathComponent(source.lastPathComponent)
        try FileManager.default.copyItem(at: source, to: target)
        return target
    }

    static func write(_ data: Data, name: String) throws -> URL {
        let place = folder.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: place, withIntermediateDirectories: true)
        let target = place.appendingPathComponent(name)
        try data.write(to: target)
        return target
    }

    static func remove(_ files: [URL]) {
        for file in files where file.path.hasPrefix(folder.path) {
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
        }
    }

    static func removeAll() {
        try? FileManager.default.removeItem(at: folder)
    }
}

struct PickedFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { PickedFile(url: try Staging.copy($0.file)) }
        FileRepresentation(importedContentType: .image) { PickedFile(url: try Staging.copy($0.file)) }
        FileRepresentation(importedContentType: .item) { PickedFile(url: try Staging.copy($0.file)) }
    }
}
