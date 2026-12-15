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

    static func decide(local: String?, remote: String?) -> CloudPDFExchangeDecision {
        if local == remote { return .unchanged }
        if remote == nil { return .upload }
        if local == nil { return .download }
        return .conflict
    }
}
