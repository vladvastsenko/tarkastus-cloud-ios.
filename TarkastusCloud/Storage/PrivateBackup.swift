import Foundation
import UIKit
import PDFKit

struct PrivateBackup: Codable {
    let version: Int
    let archive: LocalArchive
    let images: [String: Data]
    let pdfs: [String: Data]?
    // A v4 scoped copy must be rejected by every legacy replace-all reader.
    var scope: CloudBackupScope? = nil
    var isScoped: Bool { version == 4 }
    var attachmentChecksums: [String:String]? = nil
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
        guard [1,2,3,4].contains(version), isScoped == (scope != nil),
              !isScoped || (scope != .all && (pdfs ?? [:]).isEmpty) else {throw CocoaError(.fileReadCorruptFile)}
        let refs = Self.referencedImages(archive)
        if isScoped {
            _ = try CloudScopedArchive.merged(archive, into: LocalArchive())
            guard Set(refs.filter { !$0.isEmpty }) == Set(images.keys) else { throw CocoaError(.fileReadCorruptFile) }
        }
        try BackupRestorePolicy.verifyChecksums(attachmentChecksums,images:images,pdfs:pdfs ?? [:],required:version >= 3)
        try BackupRestorePolicy.requireImages(refs, available: Set(images.keys))
        for (name, data) in images {
            guard CloudPDFExchangePolicy.validName(name), UIImage(data: data) != nil else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
        for (path, data) in pdfs ?? [:] {
            guard Self.validPDFPath(path), CloudPDFExchangePolicy.validPDF(data),
                  let document=PDFDocument(data:data), !document.isLocked, document.pageCount>0 else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
    }

    @MainActor
    static func create(store: LocalReportStore, scope: CloudBackupScope = .all) throws -> URL {
        guard store.isAvailable else { throw CocoaError(.fileReadCorruptFile) }
        var images: [String: Data] = [:]
        let snapshot = try CloudScopedArchive.select(from: store.archive, scope: scope)
        let scoped = scope != .all
        let references = Set(referencedImages(snapshot).filter { !$0.isEmpty })
        var used=try JSONEncoder().encode(snapshot).count
        guard used<=BackupRestorePolicy.rawLimit else {throw CocoaError(.fileWriteOutOfSpace)}
        func readAttachment(_ url:URL)throws->Data {
            let bytes=try BackupRestorePolicy.checkedData(url,max:BackupRestorePolicy.rawLimit-used)
            used+=bytes.count
            return bytes
        }
        let fm = FileManager.default
        if fm.fileExists(atPath: PhotoFiles.directory.path) {
            for url in try fm.contentsOfDirectory(at: PhotoFiles.directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]) {
                let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                guard info.isRegularFile == true, info.isSymbolicLink != true,
                      !scoped || references.contains(url.lastPathComponent) else { continue }
                images[url.lastPathComponent] = try readAttachment(url)
            }
        }
        let root = try PDFArchive.directory()
        var pdfs: [String: Data] = [:]
        if !scoped, let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey]) {
            for case let url as URL in enumerator {
                let info = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
                if info.isSymbolicLink == true { enumerator.skipDescendants(); continue }
                guard info.isRegularFile == true, url.pathExtension.lowercased() == "pdf" else { continue }
                let relative = String(url.path.dropFirst(root.path.count + 1))
                guard validPDFPath(relative) else { throw CocoaError(.fileReadCorruptFile) }
                pdfs[relative] = try readAttachment(url)
            }
        }
        let backup = PrivateBackup(version: scoped ? 4 : 3, archive: snapshot, images: images, pdfs: pdfs,
                                   scope: scoped ? scope : nil,
                                   attachmentChecksums:BackupRestorePolicy.checksums(images:images,pdfs:pdfs))
        try backup.validateContents()
        let directory = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(scoped ? "Tarkastus-private-group-backup.json" : "Tarkastus-private-backup.json")
        do {
            let encoded=try JSONEncoder().encode(backup)
            guard encoded.count<=BackupRestorePolicy.maxBytes else {throw CocoaError(.fileWriteOutOfSpace)}
            try encoded.write(to:url,options:[.atomic,.completeFileProtection])
        } catch {try? fm.removeItem(at:directory);throw error}
        return url
    }
    static func read(_ url: URL) throws -> PrivateBackup {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let backup = try JSONDecoder().decode(PrivateBackup.self, from: BackupRestorePolicy.checkedData(url))
        try backup.validateContents()
        return backup
    }
    private static func validPDFPath(_ path: String) -> Bool {
        let parts = path.components(separatedBy: "/")
        return !path.contains("\\") && parts.count <= 32 && parts.allSatisfy { CloudPDFExchangePolicy.validName($0) } && (path as NSString).pathExtension.lowercased() == "pdf"
    }
    @MainActor
    func restore(store: LocalReportStore) throws -> URL? {
        try validateContents()
        let fm = FileManager.default
        guard store.isAvailable else { throw CocoaError(.fileWriteUnknown) }
        let next = isScoped ? try CloudScopedArchive.merged(archive, into: store.archive) : archive
        var saved: URL?
        if !isScoped {
            let safety = try Self.create(store: store)
            defer { try? fm.removeItem(at: safety.deletingLastPathComponent()) }
            let recovery = try PDFArchive.directory().deletingLastPathComponent().appendingPathComponent("Recovery", isDirectory: true)
            try fm.createDirectory(at: recovery, withIntermediateDirectories: true)
            let file = recovery.appendingPathComponent(UUID().uuidString + ".json")
            try fm.copyItem(at: safety, to: file)
            saved = file
        }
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
            guard store.commit(next) else { throw CocoaError(.fileWriteUnknown) }
        }
        return saved
    }
}
