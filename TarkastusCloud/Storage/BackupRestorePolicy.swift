import Foundation
import CryptoKit

// Foundation-only restore planning; tested independently of UIKit.
enum BackupRestorePolicy {
    // Limit untrusted JSON before decoding (base64 attachments multiply memory use).
    static let maxBytes = 256 * 1024 * 1024
    static let rawLimit = 180 * 1024 * 1024
    static func checkedData(_ source: URL, max: Int = maxBytes) throws -> Data {
        // The user can overwrite a selected backup and import it again through Files.
        // Validate its current length/type, not URL metadata cached on the first read.
        var url = source
        url.removeAllCachedResourceValues()
        let info = try url.resourceValues(forKeys: [.isRegularFileKey,.isSymbolicLinkKey,.fileSizeKey])
        guard info.isRegularFile == true, info.isSymbolicLink != true,
              let size=info.fileSize, size > 0 else { throw CocoaError(.fileReadCorruptFile) }
        guard size <= max else { throw CocoaError(.fileReadTooLarge) }
        let bytes = try Data(contentsOf:url,options:.mappedIfSafe)
        guard bytes.count == size else { throw CocoaError(.fileReadCorruptFile) }
        return bytes
    }
    static func checksums(images:[String:Data],pdfs:[String:Data])->[String:String] {
        var result:[String:String]=[:]
        func hash(_ data:Data)->String { SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined() }
        for (key,data) in images { result["image/"+key]=hash(data) }
        for (key,data) in pdfs { result["pdf/"+key]=hash(data) }
        return result
    }
    static func verifyChecksums(_ expected:[String:String]?,images:[String:Data],pdfs:[String:Data],required:Bool) throws {
        if let expected {
            guard expected == checksums(images:images,pdfs:pdfs) else { throw CocoaError(.fileReadCorruptFile) }
        } else if required { throw CocoaError(.fileReadCorruptFile) }
    }

    static func requireImages(_ references: [String], available: Set<String>) throws {
        for name in references where !name.isEmpty {
            guard CloudPDFExchangePolicy.validName(name), available.contains(name) else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
    }

    struct Write {
        let target: URL
        let data: Data
    }

    static func plan(root: URL, components: [String], data: Data, fm: FileManager = .default) throws -> Write? {
        guard !components.isEmpty, components.allSatisfy(CloudPDFExchangePolicy.validName) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        if fm.fileExists(atPath:root.path) {
            let info=try root.resourceValues(forKeys:[.isDirectoryKey,.isSymbolicLinkKey])
            guard info.isDirectory == true, info.isSymbolicLink != true else {throw CocoaError(.fileWriteFileExists)}
        }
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
                    guard try Data(contentsOf: target) == data else { throw CocoaError(.fileWriteFileExists) }
                    return nil
                }
            }
        }
        return Write(target: target, data: data)
    }

    static func apply(_ writes: [Write], options: Data.WritingOptions = [], fm: FileManager = .default,
                      commit: () throws -> Void) throws {
        var created: [URL] = []
        do {
            for write in writes {
                try fm.createDirectory(at: write.target.deletingLastPathComponent(), withIntermediateDirectories: true)
                // Never overwrite another file even if it appeared after preflight.
                try write.data.write(to: write.target, options: options.union(.withoutOverwriting))
                created.append(write.target)
            }
            try commit()
        } catch {
            for url in created.reversed() { try? fm.removeItem(at: url) }
            throw error
        }
    }
}
