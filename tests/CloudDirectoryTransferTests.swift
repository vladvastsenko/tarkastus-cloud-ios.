import Foundation

@main
struct CloudDirectoryTransferTests {
    typealias Transfer = CloudDirectoryTransfer
    let empty = Transfer.NativeDirectory(inspectors: [], clients: [], sites: [])
    let clientID = "0bc43050-55a4-4d90-8734-200000000001"
    let inspectorID = "1ac43050-55a4-4d90-8734-200000000001"

    static func main() throws {
        let suite = Self()
        let fixture = URL(fileURLWithPath: CommandLine.arguments[1])
        let data = try Data(contentsOf: fixture)
        let sample = try suite.roundTrip(data)
        try suite.repeatsAndConflicts(data, sample)
        try suite.rejectsInvalidRecords(data)
        print("Cloud directory: 3 suites passed (native round-trip, isolated conflict handling, strict validation)")
    }

    private func plan(_ data: Data, current: Transfer.NativeDirectory? = nil,
                      application: String = "tarkastus.cloud", schema: UInt32 = 1, attachments: Int = 0) throws -> Transfer.Prepared {
        try Transfer.prepareAuthenticatedRecords(data, application: application,
            appSchema: schema, attachmentCount: attachments, into: current ?? empty, revision: "fixed-revision")
    }

    private func mustFail(_ expected: Transfer.Failure, _ body: () throws -> Void) {
        do { try body(); preconditionFailure("Expected \(expected)") }
        catch let error as Transfer.Failure { precondition(error == expected, "Expected \(expected); saw \(error)") }
        catch { preconditionFailure("Unexpected error: \(error)") }
    }

    private func roundTrip(_ data: Data) throws -> Transfer.NativeDirectory {
        let prepared = try plan(data)
        precondition(prepared.additions == .init(inspectors: 1, clients: 1, sites: 2))
        precondition(prepared.conflicts.isEmpty)
        mustFail(.staleConfirmation) { _ = try prepared.confirmedDirectory(currentRevision: "new-revision") }
        let native = try prepared.confirmedDirectory(currentRevision: "fixed-revision")
        precondition(native.inspectors[0].name == "Ääni Test")
        precondition(native.inspectors[0].certificateNumber == "000123")
        precondition(native.clients[0].postalCode == "00100")
        precondition(native.clients[0].businessId == "00123-4")
        precondition(native.clients[0].contactPerson == "Łukasz")
        precondition(native.sites.allSatisfy { $0.customerId == clientID })
        precondition(native.sites[0].fieldDefinitions.map(\.label) == ["Kerros", "Huone"])
        precondition(native.sites.map(\.name) == ["Квартира", "Квартира"])
        let encoded = try Transfer.encodeRecords(native)
        let again = try plan(encoded).confirmedDirectory(currentRevision: "fixed-revision")
        precondition(native.inspectors == again.inspectors && native.clients == again.clients && native.sites == again.sites)
        return native
    }

    private func repeatsAndConflicts(_ data: Data, _ sample: Transfer.NativeDirectory) throws {
        var native = sample
        native.inspectors[0].id = inspectorID.uppercased()
        native.inspectors[0].signatureImagePath = "/native-only/private-signature.png"
        native.inspectors[0].signatureStrokes = [SignatureStroke(points: [SignaturePoint(x: 0.1, y: 0.2)])]
        native.clients[0].id = clientID.uppercased()
        native.sites = []
        let imported = try plan(data, current: native).confirmedDirectory(currentRevision: "fixed-revision")
        precondition(imported.inspectors == native.inspectors && imported.clients == native.clients)
        precondition(imported.sites.allSatisfy { $0.customerId == clientID.uppercased() })
        let exported = try Transfer.encodeRecords(imported)
        let wire = String(decoding: exported, as: UTF8.self)
        precondition(!wire.contains("signature") && !wire.contains("/native-only"))
        let repeated = try plan(exported, current: imported)
        precondition(repeated.additions == .init())
        precondition(repeated.unchanged == .init(inspectors: 1, clients: 1, sites: 2))
        native.clients[0].email = "different@example.invalid"
        let conflict = try plan(data, current: native)
        precondition(conflict.conflicts == [.init(kind: .client, id: clientID)] && conflict.additions.sites == 2)
        mustFail(.conflict) { _ = try conflict.confirmedDirectory(currentRevision: "fixed-revision") }
        precondition(native.sites.isEmpty)

        native = sample
        native.inspectors[0].name = "A\u{308}äni Test"
        let unicodeConflict = try plan(data, current: native)
        precondition(unicodeConflict.conflicts == [.init(kind: .inspector, id: inspectorID)])

        native = sample
        native.clients[0].id = "abd43050-55a4-4d90-8734-200000000001"
        native.sites = []
        let namesAlone = try plan(data, current: native).confirmedDirectory(currentRevision: "fixed-revision")
        precondition(namesAlone.clients.count == 2 && namesAlone.clients[0].name == namesAlone.clients[1].name)
    }

    private func rejectsInvalidRecords(_ source: Data) throws {
        let json = String(decoding: source, as: UTF8.self)
        func changed(_ a: String, _ b: String) -> Data { Data(json.replacingOccurrences(of: a, with: b).utf8) }
        mustFail(.wrongApplication) { _ = try plan(source, application: "tarkastus.pro") }
        mustFail(.unsupportedSchema) { _ = try plan(source, schema: 2) }
        mustFail(.unsupportedAttachment) { _ = try plan(source, attachments: 1) }
        mustFail(.wrongApplication) { _ = try plan(changed("tarkastus.cloud", "tarkastus.pro")) }
        mustFail(.unsupportedSchema) { _ = try plan(changed("\"schemaVersion\": 1", "\"schemaVersion\": 2")) }
        mustFail(.invalidJSON) { _ = try plan(changed("\"schemaVersion\": 1", "\"schemaVersion\": 1.0")) }
        mustFail(.invalidJSON) { _ = try plan(changed("\"application\": \"tarkastus.cloud\"", "\"application\": \"tarkastus.cloud\",\"applic\\u0061tion\": \"tarkastus.cloud\"")) }
        mustFail(.invalidJSON) { _ = try plan(Data([0xef, 0xbb, 0xbf]) + source) }
        mustFail(.invalidJSON) { _ = try plan(source + Data("{}".utf8)) }
        mustFail(.invalidShape) { _ = try plan(changed("\"name\":\"Ääni Test\"", "\"name\":\"Ääni Test\",\"signatureImagePath\":\"/private.png\"")) }
        mustFail(.invalidShape) { _ = try plan(changed("\"phone\":\"\"", "\"phone\":null")) }
        mustFail(.invalidID) { _ = try plan(changed(inspectorID, "../path")) }
        mustFail(.missingClient) { _ = try plan(changed("\"clientId\":\"\(clientID)\"", "\"clientId\":\"0ec43050-55a4-4d90-8734-200000000001\"")) }
        mustFail(.duplicateID) { _ = try plan(changed("2dc43050-55a4-4d90-8734-200000000002", "2DC43050-55A4-4D90-8734-200000000001")) }
        mustFail(.duplicateID) { _ = try plan(changed("3ec43050-55a4-4d90-8734-200000000002", "3ec43050-55a4-4d90-8734-200000000001")) }
        mustFail(.limitExceeded) { _ = try plan(Data(repeating: 32, count: Transfer.maxRecordBytes + 1)) }
        mustFail(.limitExceeded) { _ = try plan(changed("Ääni Test", String(repeating: "ä", count: 2049))) }
        let optional = try plan(changed(",\"fieldDefinitions\":[]", "")).confirmedDirectory(currentRevision: "fixed-revision")
        precondition(optional.sites[1].fieldDefinitions.isEmpty)
    }
}
