import Foundation
import PDFKit

// Android's current shared PDF layout. PDFs are immutable snapshots:
// a conflicting file is never overwritten or deleted by synchronization.
enum PDFSync {
    static let remoteFolder = "TarkastusCloud_PDF"

    static func sync(client: DriveClient, company: String, account: String) async throws -> String {
        guard !company.isEmpty, company != "root", !account.isEmpty else { throw DriveError.invalidName }
        let remote = try await client.ensureFolder(name: remoteFolder, parent: company)
        let root = try PDFArchive.directory()
        var uploaded = 0, downloaded = 0, conflicts = 0
        let fm = FileManager.default
        let folderType = "application/vnd.google-apps.folder"
        func usablePDF(_ data:Data)->Bool {
            CloudPDFExchangePolicy.validPDF(data) && data.count<=100*1024*1024 &&
            { guard let pdf=PDFDocument(data:data),!pdf.isLocked else{return false};return pdf.pageCount>0 }()
        }
        func readPDF(_ url:URL)throws->Data {
            let info=try url.resourceValues(forKeys:[.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
            guard info.isRegularFile==true,info.isSymbolicLink != true,let size=info.fileSize,size>0,size<=100*1024*1024 else {throw CocoaError(.fileReadTooLarge)}
            let data=try Data(contentsOf:url,options:.mappedIfSafe)
            guard data.count==size else {throw DriveError.invalidResponse}
            return data
        }

        func walk(_ localRoot: URL, _ remoteID: String, _ depth: Int) async throws {
            guard depth <= 32 else { throw DriveError.invalidResponse }
            let items = try await client.children(of: remoteID)
            let entries = try fm.contentsOfDirectory(at: localRoot,
                includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey],
                options: [.skipsHiddenFiles])
            var files: [String: URL] = [:]
            var folders: [String: URL] = [:]
            for entry in entries {
                let name = entry.lastPathComponent
                guard CloudPDFExchangePolicy.validName(name) else { continue }
                let values = try entry.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey])
                guard values.isSymbolicLink != true else { continue }
                if values.isDirectory == true { folders[name] = entry }
                else if values.isRegularFile == true && CloudPDFExchangePolicy.isPDF(name) { files[name] = entry }
            }

            let remoteFolders = items.filter { $0.mimeType == folderType && CloudPDFExchangePolicy.validName($0.name) }
            let folderNames = Set(folders.keys).union(remoteFolders.map(\.name))
            for name in folderNames.sorted() {
                let matches = items.filter { $0.name == name }
                guard matches.count <= 1, matches.allSatisfy({ $0.mimeType == folderType }) else { throw DriveError.ambiguousName }
                let child = localRoot.appendingPathComponent(name, isDirectory: true)
                if folders[name] == nil {
                    guard !fm.fileExists(atPath: child.path) else { throw DriveError.ambiguousName }
                    try fm.createDirectory(at: child, withIntermediateDirectories: false)
                }
                let id: String
                if let existing = matches.first { id = existing.id }
                else { id = try await client.ensureFolder(name: name, parent: remoteID) }
                try await walk(child, id, depth + 1)
            }

            let remotePDFs = items.filter { $0.mimeType == "application/pdf" && CloudPDFExchangePolicy.isPDF($0.name) }
            let names = Set(files.keys).union(remotePDFs.map(\.name))
            for name in names.sorted() {
                let matches = items.filter { $0.name == name }
                guard matches.count <= 1, matches.allSatisfy({ $0.mimeType == "application/pdf" }) else { throw DriveError.ambiguousName }
                let url = localRoot.appendingPathComponent(name)
                let localData = try files[name].map { try readPDF($0) }
                if let localData, !usablePDF(localData) { throw DriveError.invalidResponse }
                let remoteData: Data?
                if let item = matches.first {
                    let bytes = try await client.download(id: item.id)
                    guard usablePDF(bytes) else { throw DriveError.invalidResponse }
                    remoteData = bytes
                } else { remoteData = nil }

                switch CloudPDFExchangePolicy.decide(local: localData.map(SyncPolicy.hash), remote: remoteData.map(SyncPolicy.hash)) {
                case .unchanged: break
                case .conflict:
                    // Keep both originals where they are. No last-writer-wins and no remote deletion.
                    // The UI can offer explicit conflict resolution in a subsequent step.
                    conflicts += 1
                case .upload:
                    guard let localData else { throw DriveError.invalidResponse }
                    let current = try await client.children(of: remoteID)
                    guard !current.contains(where: { $0.name == name }) else { throw DriveError.ambiguousName }
                    let pending = "tarkastus-pending-" + UUID().uuidString.lowercased() + ".pdf"
                    let id = try await client.upload(name: pending, parent: remoteID, data: localData, mimeType: "application/pdf")
                    let verified = try await client.download(id: id)
                    guard SyncPolicy.hash(verified) == SyncPolicy.hash(localData) else { throw DriveError.invalidResponse }
                    try await client.publishStagedPDF(id: id, parent: remoteID, pendingName: pending, finalName: name)
                    uploaded += 1
                case .download:
                    guard let remoteData, !fm.fileExists(atPath: url.path) else { throw DriveError.ambiguousName }
                    // Stage outside the archive so an interrupted download is never published.
                    let stage = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".pdf")
                    defer { try? fm.removeItem(at: stage) }
                    try remoteData.write(to: stage, options: .atomic)
                    guard SyncPolicy.hash(try Data(contentsOf: stage)) == SyncPolicy.hash(remoteData) else { throw DriveError.invalidResponse }
                    // moveItem refuses an existing destination, including a concurrent local export.
                    try fm.moveItem(at: stage, to: url)
                    downloaded += 1
                }
            }
        }
        try await walk(root, remote, 0)
        return String(format: AppMessage.text("Uploaded: %d, downloaded: %d, conflicts preserved: %d"), uploaded, downloaded, conflicts)
    }
}
