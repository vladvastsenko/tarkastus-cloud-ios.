import Foundation
import UIKit

struct PrivateBackup: Codable {
    let version: Int
    let archive: LocalArchive
    let images: [String: Data]
    let pdfs: [String: Data]?
    @MainActor
    static func create(store: LocalReportStore) throws -> URL {
        guard store.isAvailable else { throw CocoaError(.fileReadCorruptFile) }
        var images: [String: Data] = [:]
        let fm = FileManager.default
        if fm.fileExists(atPath: PhotoFiles.directory.path) {
            for url in try fm.contentsOfDirectory(at: PhotoFiles.directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]) {
                let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard info.isRegularFile == true, info.isSymbolicLink != true else { continue }
                images[url.lastPathComponent] = try Data(contentsOf: url)
            }
        }
        let root = try PDFArchive.directory()
        var pdfs: [String: Data] = [:]
        if let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]) {
            for case let url as URL in enumerator {
                let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                if info.isSymbolicLink == true { enumerator.skipDescendants(); continue }
                guard info.isRegularFile == true, url.pathExtension.lowercased() == "pdf" else { continue }
                let relative = String(url.path.dropFirst(root.path.count + 1))
                guard validPDFPath(relative) else { throw CocoaError(.fileReadCorruptFile) }
                pdfs[relative] = try Data(contentsOf: url)
            }
        }
        let backup = PrivateBackup(version: 2, archive: store.archive, images: images, pdfs: pdfs)
        let directory = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("Tarkastus-private-backup.json")
        try JSONEncoder().encode(backup).write(to: url, options: [.atomic, .completeFileProtection])
        return url
    }
    static func read(_ url: URL) throws -> PrivateBackup {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let backup = try JSONDecoder().decode(PrivateBackup.self, from: Data(contentsOf: url))
        guard [1, 2].contains(backup.version) else { throw CocoaError(.fileReadCorruptFile) }
        for (name, data) in backup.images {
            guard !name.isEmpty, name == (name as NSString).lastPathComponent, name != ".", name != "..", !name.contains("\\"), UIImage(data: data) != nil else { throw CocoaError(.fileReadCorruptFile) }
        }
        for (path, data) in backup.pdfs ?? [:] {
            guard validPDFPath(path), data.starts(with: Data("%PDF-".utf8)) else { throw CocoaError(.fileReadCorruptFile) }
        }
        return backup
    }
    private static func validPDFPath(_ path: String) -> Bool {
        let parts = path.components(separatedBy: "/")
        return !path.contains("\\") && parts.count <= 32 && parts.allSatisfy { CloudPDFExchangePolicy.validName($0) } && (path as NSString).pathExtension.lowercased() == "pdf"
    }
    @MainActor
    func restore(store: LocalReportStore) throws -> URL {
        let fm = FileManager.default
        let safety = try Self.create(store: store)
        let recovery = try PDFArchive.directory().deletingLastPathComponent().appendingPathComponent("Recovery", isDirectory: true)
        try fm.createDirectory(at: recovery, withIntermediateDirectories: true)
        let saved = recovery.appendingPathComponent(UUID().uuidString + ".json")
        try fm.copyItem(at: safety, to: saved)
        defer { try? fm.removeItem(at: safety.deletingLastPathComponent()) }
        let pdfRoot = try PDFArchive.directory()
        var writes: [(URL, Data)] = []
        // Validate ALL destination paths and existing contents before writing any file.
        func preflight(_ root: URL, _ components: [String], _ data: Data) throws {
            var target = root
            for (index, component) in components.enumerated() {
                target = target.appendingPathComponent(component)
                let isLast = index == components.count - 1
                if let info = try? fm.attributesOfItem(atPath: target.path) {
                    let type = info[.type] as? FileAttributeType
                    guard type == (isLast ? .typeRegular : .typeDirectory) else {
                        throw CocoaError(.fileWriteFileExists)
                    }
                    if isLast {
                        guard try Data(contentsOf: target) == data else {
                            throw CocoaError(.fileWriteFileExists)
                        }
                        return
                    }
                }
            }
            writes.append((target, data))
        }
        for (name, data) in images {
            guard CloudPDFExchangePolicy.validName(name), UIImage(data: data) != nil else {
                throw CocoaError(.fileReadCorruptFile)
            }
            try preflight(PhotoFiles.directory, [name], data)
        }
        for (path, data) in pdfs ?? [:] {
            guard Self.validPDFPath(path), CloudPDFExchangePolicy.validPDF(data) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            try preflight(pdfRoot, path.components(separatedBy: "/"), data)
        }
        // All writes are additive; roll back only files created by this restore if it fails.
        var created: [URL] = []
        do {
            for (target, data) in writes {
                try fm.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: target, options: [.withoutOverwriting, .completeFileProtectionUntilFirstUserAuthentication])
                created.append(target)
            }
            guard store.commit(archive) else { throw CocoaError(.fileWriteUnknown) }
        } catch {
            for url in created.reversed() { try? fm.removeItem(at: url) }
            throw error
        }
        return saved
    }
}
