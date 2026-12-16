import Foundation

@main
struct BackupRestorePolicyTests {
    enum Failure: Error { case expected }
    static func main() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        try BackupRestorePolicy.requireImages(["", "photo.jpg", "photo.jpg", "plan_1.png"], available: ["photo.jpg", "plan_1.png"])
        for missing in ["missing.jpg", "../outside.jpg", "bad/name.png"] {
            do {
                try BackupRestorePolicy.requireImages([missing], available: ["photo.jpg", "../outside.jpg", "bad/name.png"])
                fatalError("Missing or unsafe image reference accepted")
            } catch {}
        }
        let original = Data("original".utf8)
        let changed = Data("changed".utf8)
        let checksums=BackupRestorePolicy.checksums(images:["a.jpg":original],pdfs:["a.pdf":changed])
        try BackupRestorePolicy.verifyChecksums(checksums,images:["a.jpg":original],pdfs:["a.pdf":changed],required:true)
        try BackupRestorePolicy.verifyChecksums(nil,images:[:],pdfs:[:],required:false)
        for expected in [nil,checksums] as [[String:String]?] {
            do {
                try BackupRestorePolicy.verifyChecksums(expected,images:["a.jpg":changed],pdfs:["a.pdf":changed],required:true)
                fatalError("Missing or damaged attachment checksum accepted")
            } catch {}
        }
        let existing = root.appendingPathComponent("existing.pdf")
        try original.write(to: existing)
        do { _ = try BackupRestorePolicy.checkedData(existing,max:1);fatalError("Oversized input accepted") } catch {}
        precondition(try! BackupRestorePolicy.checkedData(existing) == original)
        let replaced = root.appendingPathComponent("replaced-backup.json")
        try original.write(to: replaced)
        precondition(try! BackupRestorePolicy.checkedData(replaced) == original)
        try changed.write(to: replaced, options: [.atomic])
        precondition(try! BackupRestorePolicy.checkedData(replaced) == changed)
        let same = try BackupRestorePolicy.plan(root: root, components: ["existing.pdf"], data: original)
        precondition(same == nil)
        for components in [["existing.pdf"], ["..", "unsafe.pdf"], ["existing.pdf", "child.pdf"]] {
            do {
                _ = try BackupRestorePolicy.plan(root: root, components: components, data: changed)
                fatalError("Conflict or invalid path was accepted")
            } catch {}
        }
        let link = root.appendingPathComponent("link")
        try fm.createSymbolicLink(at: link, withDestinationURL: root)
        do {
            _ = try BackupRestorePolicy.plan(root: root, components: ["link", "unsafe.pdf"], data: changed)
            fatalError("Symbolic link accepted")
        } catch {}
        let new = try BackupRestorePolicy.plan(root: root, components: ["nested", "new.pdf"], data: changed)!
        do {
            try BackupRestorePolicy.apply([new]) { throw Failure.expected }
            fatalError("Commit failure swallowed")
        } catch Failure.expected {}
        precondition(!fm.fileExists(atPath: new.target.path))
        let untouched = try Data(contentsOf: existing)
        precondition(untouched == original)
        try BackupRestorePolicy.apply([new]) {}
        let written = try Data(contentsOf: new.target)
        precondition(written == changed)
        // Simulate a file appearing between planning and restore.
        let race = try BackupRestorePolicy.plan(root: root, components: ["race.pdf"], data: changed)!
        try original.write(to: race.target)
        do {
            try BackupRestorePolicy.apply([race]) {}
            fatalError("Concurrent file overwritten")
        } catch {}
        let preserved = try Data(contentsOf: race.target)
        precondition(preserved == original)
        print("Backup restore conflict, rollback and no-overwrite tests OK")
    }
}
