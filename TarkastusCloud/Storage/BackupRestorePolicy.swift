import Foundation

// Foundation-only restore planning; tested independently of UIKit.
enum BackupRestorePolicy {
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
