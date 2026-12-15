import Foundation
import UIKit

struct PrivateBackup: Codable {
    let version: Int
    let archive: LocalArchive
    let images: [String: Data]
    let pdfs: [String: Data]?
    // Include original and annotated evidence, custom fields, plans, signatures and profile assets.
    private static func referencedImages(_ archive: LocalArchive) -> [String] {
        var paths = [archive.settings.logoPath, archive.settings.signatureImagePath]
        paths += (archive.settings.inspectorProfiles ?? []).map(\.signatureImagePath)
        for report in archive.waterproofing {
            paths += [report.logoPath, report.signatureImagePath]
            paths += report.photos.map(\.filePath)
        }
        for report in archive.general {
            paths += [report.logoPath, report.signatureImagePath]
            for observation in report.observations {
                for photo in observation.photos {
                    paths += [photo.filePath, photo.annotatedPath]
                }
            }
            for page in report.planPages ?? [] {
                paths.append(page.imagePath)
                if let annotation = page.annotatedPath { paths.append(annotation) }
            }
            for section in report.customSections ?? [] {
                for field in section.fields { paths += field.attachments }
            }
        }
        return paths
    }

    private func validateContents() throws {
        try BackupRestorePolicy.requireImages(Self.referencedImages(archive), available: Set(images.keys))
        for (name, data) in images {
            guard CloudPDFExchangePolicy.validName(name), UIImage(data: data) != nil else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
        for (path, data) in pdfs ?? [:] {
            guard Self.validPDFPath(path), CloudPDFExchangePolicy.validPDF(data) else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
    }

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
        try backup.validateContents()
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
        try backup.validateContents()
        return backup
    }
    private static func validPDFPath(_ path: String) -> Bool {
        let parts = path.components(separatedBy: "/")
        return !path.contains("\\") && parts.count <= 32 && parts.allSatisfy { CloudPDFExchangePolicy.validName($0) } && (path as NSString).pathExtension.lowercased() == "pdf"
    }
    @MainActor
    func restore(store: LocalReportStore) throws -> URL {
        try validateContents()
        let fm = FileManager.default
        let safety = try Self.create(store: store)
        let recovery = try PDFArchive.directory().deletingLastPathComponent().appendingPathComponent("Recovery", isDirectory: true)
        try fm.createDirectory(at: recovery, withIntermediateDirectories: true)
        let saved = recovery.appendingPathComponent(UUID().uuidString + ".json")
        try fm.copyItem(at: safety, to: saved)
        defer { try? fm.removeItem(at: safety.deletingLastPathComponent()) }
        let pdfRoot = try PDFArchive.directory()
        var writes: [BackupRestorePolicy.Write] = []
        func preflight(_ root: URL, _ components: [String], _ data: Data) throws {
            if let write = try BackupRestorePolicy.plan(root: root, components: components, data: data, fm: fm) {
                writes.append(write)
            }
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
        try BackupRestorePolicy.apply(writes, options: .completeFileProtectionUntilFirstUserAuthentication, fm: fm) {
            guard store.commit(archive) else { throw CocoaError(.fileWriteUnknown) }
        }
        return saved
    }
}
