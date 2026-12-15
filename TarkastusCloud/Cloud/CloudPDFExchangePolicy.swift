import Foundation

enum CloudPDFExchangeDecision: Equatable {
    case unchanged, upload, download, conflict
}

enum CloudPDFExchangePolicy {
    static func validName(_ name: String) -> Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !name.hasPrefix(".") &&
        !name.hasPrefix("tarkastus-pending-") &&
        !name.contains("/") && !name.contains("\\") &&
        !name.contains("\u{0}")
    }

    static func isPDF(_ name: String) -> Bool {
        validName(name) && (name as NSString).pathExtension.lowercased() == "pdf"
    }

    static func validPDF(_ data: Data) -> Bool {
        data.starts(with: Data("%PDF-".utf8))
    }

    // Preserve the usual report name on the first export; a new version cannot replace an archived PDF.
    static func storeSnapshot(_ data: Data, name: String, directory: URL, fm: FileManager = .default) throws -> URL {
        guard validPDF(data) else { throw CocoaError(.fileReadCorruptFile) }
        let unsafe = CharacterSet(charactersIn: "/\\\\:*?\"<>|").union(.controlCharacters)
        let cleaned = name.components(separatedBy: unsafe).joined(separator: "_")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        var stem = ""
        for character in cleaned {
            if stem.utf8.count + String(character).utf8.count > 180 { break }
            stem.append(character)
        }
        if !validName(stem) { stem = "PDF_" + stem }
        // Write to an ignored staging name in the same directory, then move without overwriting.
        let temporary = directory.appendingPathComponent(".tarkastus-export-" + UUID().uuidString)
        defer { try? fm.removeItem(at: temporary) }
        try data.write(to: temporary, options: .atomic)
        for version in 1...10_000 {
            let suffix = version == 1 ? "" : "_\(version)"
            let target = directory.appendingPathComponent(stem + suffix + ".pdf")
            if fm.fileExists(atPath: target.path) { continue }
            do {
                try fm.moveItem(at: temporary, to: target)
                return target
            } catch {
                if fm.fileExists(atPath: target.path) { continue }
                throw error
            }
        }
        throw CocoaError(.fileWriteFileExists)
    }

    static func decide(local: String?, remote: String?) -> CloudPDFExchangeDecision {
        if local == remote { return .unchanged }
        if remote == nil { return .upload }
        if local == nil { return .download }
        return .conflict
    }
}
