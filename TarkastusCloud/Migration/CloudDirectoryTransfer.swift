import Foundation
import CoreFoundation

/// Product records only. The caller must fully authenticate and validate the outer
/// VLADIXFR manifest and all entry bodies before supplying bytes to this layer.
enum CloudDirectoryTransfer {
    static let application = "tarkastus.cloud"
    static let schemaVersion: UInt32 = 1
    static let maxRecordBytes = 4 * 1024 * 1024
    private static let maxRecordCount = 10_000
    private static let maxTextBytes = 4_096

    enum Failure: Error, Equatable {
        case wrongApplication, unsupportedSchema, unsupportedAttachment, invalidJSON, invalidShape
        case limitExceeded, invalidID, duplicateID, missingClient, conflict, staleConfirmation
    }

    struct NativeDirectory {
        var inspectors: [InspectorProfile]
        var clients: [CustomerProfile]
        var sites: [CustomerSite]
    }

    enum Kind: String, Equatable {
        case inspector, client, site
    }

    struct Conflict: Equatable {
        let kind: Kind
        let id: String
    }

    struct Count: Equatable {
        var inspectors = 0
        var clients = 0
        var sites = 0
    }

    struct Prepared {
        let additions: Count
        let unchanged: Count
        let conflicts: [Conflict]
        fileprivate let revision: String
        fileprivate let candidate: NativeDirectory

        /// No storage write. The caller must supply the live revision of the intended
        /// destination and atomically commit only these directory slices after review.
        func confirmedDirectory(currentRevision: String) throws -> NativeDirectory {
            guard !currentRevision.isEmpty, currentRevision == revision else { throw Failure.staleConfirmation }
            guard conflicts.isEmpty else { throw Failure.conflict }
            return candidate
        }
    }

    private struct Inspector: Codable {
        let id: String
        let name: String
        let certificateNumber: String
        let phone: String
        let email: String
    }
    private struct Client: Codable {
        let id: String
        let name: String
        let businessId: String
        let address: String
        let postalCode: String
        let city: String
        let contactPerson: String
        let phone: String
        let email: String
    }
    private struct Field: Codable {
        let id: String
        let label: String
    }
    private struct Site: Codable {
        let id: String
        let clientId: String
        let name: String
        let address: String
        let fieldDefinitions: [Field]
    }
    private struct Records: Codable {
        let schemaVersion: UInt32
        let application: String
        let inspectors: [Inspector]
        let clients: [Client]
        let sites: [Site]
    }

    /// Does not read reports, unsigned settings, signature paths, or APK archives.
    static func encodeRecords(_ directory: NativeDirectory) throws -> Data {
        let records = try mapped(directory)
        let encoded = try json(records)
        guard encoded.count <= maxRecordBytes else { throw Failure.limitExceeded }
        return encoded
    }

    /// Prepare a whole-directory append-only import. Same-ID, byte-identical text
    /// and matching relationships are no-ops; any conflict blocks all additions.
    static func prepareAuthenticatedRecords(_ bytes: Data, application outerApp: String,
        appSchema outerSchema: UInt32, attachmentCount: Int, into existing: NativeDirectory,
        revision: String) throws -> Prepared {
        guard outerApp == application else { throw Failure.wrongApplication }
        guard outerSchema == schemaVersion else { throw Failure.unsupportedSchema }
        guard attachmentCount == 0 else { throw Failure.unsupportedAttachment }
        guard !revision.isEmpty else { throw Failure.staleConfirmation }
        let source = try decodeRecords(bytes)
        let target = try mapped(existing)
        let oldInspectors = Dictionary(uniqueKeysWithValues: target.inspectors.map { ($0.id, $0) })
        let oldClients = Dictionary(uniqueKeysWithValues: target.clients.map { ($0.id, $0) })
        let oldSites = Dictionary(uniqueKeysWithValues: target.sites.map { ($0.id, $0) })
        var clientStorageID = try Dictionary(uniqueKeysWithValues: existing.clients.map { (try sid($0.id), $0.id) })
        var candidate = existing
        var additions = Count()
        var unchanged = Count()
        var conflicts = [Conflict]()

        func equalBytes<T: Encodable>(_ a: T, _ b: T) throws -> Bool { try json(a) == json(b) }

        for row in source.inspectors {
            if let old = oldInspectors[row.id] {
                if try equalBytes(old, row) { unchanged.inspectors += 1 }
                else { conflicts.append(Conflict(kind: .inspector, id: row.id)) }
            } else {
                candidate.inspectors.append(InspectorProfile(id: row.id, name: row.name,
                    certificateNumber: row.certificateNumber, phone: row.phone, email: row.email))
                additions.inspectors += 1
            }
        }
        for row in source.clients {
            if let old = oldClients[row.id] {
                if try equalBytes(old, row) { unchanged.clients += 1 }
                else { conflicts.append(Conflict(kind: .client, id: row.id)) }
            } else {
                candidate.clients.append(CustomerProfile(id: row.id, name: row.name, businessId: row.businessId,
                    address: row.address, postalCode: row.postalCode, city: row.city,
                    contactPerson: row.contactPerson, phone: row.phone, email: row.email))
                clientStorageID[row.id] = row.id
                additions.clients += 1
            }
        }
        for row in source.sites {
            if let old = oldSites[row.id] {
                if try equalBytes(old, row) { unchanged.sites += 1 }
                else { conflicts.append(Conflict(kind: .site, id: row.id)) }
            } else {
                // Legacy iOS UI compares stored string IDs exactly. Use the existing
                // client's casing on new references and never rewrite old IDs.
                guard let parent = clientStorageID[row.clientId] else { throw Failure.missingClient }
                candidate.sites.append(CustomerSite(id: row.id, customerId: parent,
                    name: row.name, address: row.address,
                    fieldDefinitions: row.fieldDefinitions.map { SiteFieldDefinition(id: $0.id, label: $0.label) }))
                additions.sites += 1
            }
        }
        return Prepared(additions: additions, unchanged: unchanged, conflicts: conflicts,
            revision: revision, candidate: candidate)
    }

    private static func mapped(_ native: NativeDirectory) throws -> Records {
        let inspectors = try native.inspectors.map {
            try Inspector(id: sid($0.id), name: checkedText($0.name),
                certificateNumber: checkedText($0.certificateNumber), phone: checkedText($0.phone), email: checkedText($0.email))
        }
        let clients = try native.clients.map {
            try Client(id: sid($0.id), name: checkedText($0.name), businessId: checkedText($0.businessId),
                address: checkedText($0.address), postalCode: checkedText($0.postalCode), city: checkedText($0.city),
                contactPerson: checkedText($0.contactPerson), phone: checkedText($0.phone), email: checkedText($0.email))
        }
        let sites = try native.sites.map {
            try Site(id: sid($0.id), clientId: sid($0.customerId), name: checkedText($0.name), address: checkedText($0.address),
                fieldDefinitions: $0.fieldDefinitions.map { try Field(id: sid($0.id), label: checkedText($0.label)) })
        }
        return try validated(inspectors, clients, sites)
    }

    private static func decodeRecords(_ data: Data) throws -> Records {
        guard data.count <= maxRecordBytes else { throw Failure.limitExceeded }
        var scanner = try CloudDirectoryJSONScanner(data)
        try scanner.scan()
        guard let decoded = try? JSONSerialization.jsonObject(with: data),
              let root = decoded as? [String: Any] else { throw Failure.invalidJSON }
        try exact(root, ["schemaVersion", "application", "inspectors", "clients", "sites"])
        guard try text(root, "application") == application else { throw Failure.wrongApplication }
        guard let version = root["schemaVersion"] as? NSNumber, CFGetTypeID(version) != CFBooleanGetTypeID(),
              version.doubleValue == Double(schemaVersion) else { throw Failure.unsupportedSchema }

        let inspectors = try rows(root, "inspectors").map { row in
            try exact(row, ["id", "name", "certificateNumber", "phone", "email"])
            return try Inspector(id: sid(text(row, "id")), name: text(row, "name"),
                certificateNumber: text(row, "certificateNumber"), phone: text(row, "phone"), email: text(row, "email"))
        }
        let clients = try rows(root, "clients").map { row in
            try exact(row, ["id", "name", "businessId", "address", "postalCode", "city", "contactPerson", "phone", "email"])
            return try Client(id: sid(text(row, "id")), name: text(row, "name"), businessId: text(row, "businessId"),
                address: text(row, "address"), postalCode: text(row, "postalCode"), city: text(row, "city"),
                contactPerson: text(row, "contactPerson"), phone: text(row, "phone"), email: text(row, "email"))
        }
        let sites = try rows(root, "sites").map { row in
            try exact(row, ["id", "clientId", "name", "address"], optional: ["fieldDefinitions"])
            let definitions = try (row["fieldDefinitions"] == nil ? [] : rows(row, "fieldDefinitions")).map { definition in
                try exact(definition, ["id", "label"])
                return try Field(id: sid(text(definition, "id")), label: text(definition, "label"))
            }
            return try Site(id: sid(text(row, "id")), clientId: sid(text(row, "clientId")),
                name: text(row, "name"), address: text(row, "address"), fieldDefinitions: definitions)
        }
        return try validated(inspectors, clients, sites)
    }

    private static func validated(_ inspectors: [Inspector], _ clients: [Client], _ sites: [Site]) throws -> Records {
        var count = inspectors.count + clients.count + sites.count
        guard count <= maxRecordCount else { throw Failure.limitExceeded }
        try unique(inspectors.map(\.id))
        try unique(clients.map(\.id))
        try unique(sites.map(\.id))
        let parents = Set(clients.map(\.id))
        for site in sites {
            count += site.fieldDefinitions.count
            guard count <= maxRecordCount else { throw Failure.limitExceeded }
            try unique(site.fieldDefinitions.map(\.id))
            guard parents.contains(site.clientId) else { throw Failure.missingClient }
        }
        return Records(schemaVersion: schemaVersion, application: application,
            inspectors: inspectors.sorted { $0.id < $1.id }, clients: clients.sorted { $0.id < $1.id }, sites: sites.sorted { $0.id < $1.id })
    }

    private static func unique(_ ids: [String]) throws {
        guard Set(ids).count == ids.count else { throw Failure.duplicateID }
    }

    private static func sid(_ id: String) throws -> String {
        guard id.utf8.count == 36, let value = UUID(uuidString: id),
              value.uuidString.lowercased() == id.lowercased() else { throw Failure.invalidID }
        return value.uuidString.lowercased()
    }

    private static func checkedText(_ value: String) throws -> String {
        guard !value.utf8.contains(0) else { throw Failure.invalidShape }
        guard value.utf8.count <= maxTextBytes else { throw Failure.limitExceeded }
        return value
    }

    private static func text(_ row: [String: Any], _ key: String) throws -> String {
        guard let value = row[key] as? String else { throw Failure.invalidShape }
        return try checkedText(value)
    }

    private static func rows(_ row: [String: Any], _ key: String) throws -> [[String: Any]] {
        guard let items = row[key] as? [[String: Any]] else { throw Failure.invalidShape }
        guard items.count <= maxRecordCount else { throw Failure.limitExceeded }
        return items
    }

    private static func exact(_ row: [String: Any], _ required: Set<String>, optional: Set<String> = []) throws {
        let keys = Set(row.keys)
        guard required.isSubset(of: keys), keys.isSubset(of: required.union(optional)) else { throw Failure.invalidShape }
    }

    private static func json<T: Encodable>(_ value: T) throws -> Data {
        let coder = JSONEncoder()
        coder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try coder.encode(value)
    }
}

/// Foundation JSON decoders coalesce repeated keys. Preflight bounded UTF-8 bytes
/// to reject duplicates (including JSON escapes), then use Foundation for full
/// value/type decoding. All numeric values in this product schema are integers.
private struct CloudDirectoryJSONScanner {
    private let bytes: [UInt8]
    private var offset = 0

    init(_ data: Data) throws {
        guard String(data: data, encoding: .utf8) != nil,
              !data.starts(with: [0xEF, 0xBB, 0xBF]) else { throw CloudDirectoryTransfer.Failure.invalidJSON }
        bytes = Array(data)
    }

    mutating func scan() throws {
        try value(0)
        spaces()
        guard offset == bytes.count else { throw CloudDirectoryTransfer.Failure.invalidJSON }
    }

    private mutating func spaces() {
        while offset < bytes.count && [9, 10, 13, 32].contains(bytes[offset]) { offset += 1 }
    }

    private mutating func take(_ byte: UInt8) -> Bool {
        spaces()
        guard offset < bytes.count && bytes[offset] == byte else { return false }
        offset += 1
        return true
    }

    private mutating func stringRange() throws -> Range<Int> {
        spaces()
        let start = offset
        guard take(34) else { throw CloudDirectoryTransfer.Failure.invalidJSON }
        while offset < bytes.count {
            let item = bytes[offset]
            offset += 1
            if item == 34 { return start..<offset }
            guard item >= 32 else { throw CloudDirectoryTransfer.Failure.invalidJSON }
            if item == 92 {
                guard offset < bytes.count else { throw CloudDirectoryTransfer.Failure.invalidJSON }
                offset += 1
            }
        }
        throw CloudDirectoryTransfer.Failure.invalidJSON
    }

    private mutating func value(_ depth: Int) throws {
        spaces()
        guard depth <= 16, offset < bytes.count else { throw CloudDirectoryTransfer.Failure.invalidJSON }
        if take(123) { // {
            if take(125) { return }
            var seen = Set<String>()
            repeat {
                let key = try stringRange()
                guard key.count <= 256, let decoded = try? JSONDecoder().decode(String.self, from: Data(bytes[key])),
                      seen.insert(decoded).inserted, take(58) else { throw CloudDirectoryTransfer.Failure.invalidJSON }
                try value(depth + 1)
            } while take(44)
            guard take(125) else { throw CloudDirectoryTransfer.Failure.invalidJSON }
        } else if take(91) { // [
            if take(93) { return }
            repeat { try value(depth + 1) } while take(44)
            guard take(93) else { throw CloudDirectoryTransfer.Failure.invalidJSON }
        } else if bytes[offset] == 34 {
            _ = try stringRange()
        } else {
            let start = offset
            while offset < bytes.count && ![9, 10, 13, 32, 44, 93, 125].contains(bytes[offset]) { offset += 1 }
            guard offset > start else { throw CloudDirectoryTransfer.Failure.invalidJSON }
            let atom = bytes[start..<offset]
            if atom.first == 45 || atom.first.map({ (48...57).contains($0) }) == true {
                guard !atom.contains(46), !atom.contains(69), !atom.contains(101) else {
                    throw CloudDirectoryTransfer.Failure.invalidJSON
                }
            }
        }
    }
}
