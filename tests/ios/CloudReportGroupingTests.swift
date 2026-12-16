import Foundation
import XCTest
@testable import TarkastusCloud

final class CloudReportGroupingTests: XCTestCase {
    private func record(_ id: String, _ client: String, _ site: String, _ name: String = "Workshop", _ address: String = "Street 1") -> GeneralInspectionReport {
        var report = GeneralInspectionReport(reportType: UniversalReportType.inspection.rawValue)
        report.id = id
        report.customerId = client
        report.siteId = site
        report.siteName = name
        report.siteAddress = address
        return report
    }

    private func archive() -> LocalArchive {
        var model = LocalArchive()
        model.customers = [CustomerProfile(id: "a", name: "Example"), CustomerProfile(id: "b", name: "Example")]
        model.sites = [CustomerSite(id: "aa", customerId: "a", name: "Workshop", address: "Street 1"),
                       CustomerSite(id: "bb", customerId: "b", name: "Workshop", address: "Street 1"),
                       CustomerSite(id: "ab", customerId: "a", name: "Workshop", address: "Street 2")]
        model.general = [record("first", "a", "aa"), record("other-client", "b", "bb"), record("second-site", "a", "ab"),
                         record("old", "a", ""), record("no-site", "a", "", "", "")]
        return model
    }

    func testStableLinksSeparateSameNamesAndResolveOnlyUnambiguousLegacyObject() {
        let model = archive(), grouping = CloudReportGrouping(model)
        let keys = model.general.map { grouping.key(.init($0)) }
        XCTAssertEqual(keys[0], keys[3])
        XCTAssertNotEqual(keys[0], keys[1])
        XCTAssertNotEqual(grouping.clientLabel(keys[0].client, sample: .init(model.general[0]), language: "en"),
                          grouping.clientLabel(keys[1].client, sample: .init(model.general[1]), language: "en"))
        XCTAssertNotEqual(keys[0], keys[2])
        XCTAssertEqual(keys[4].site, .unassigned)
        var legacy = record("legacy", "", "", "Workshop", "")
        legacy.customerName = "Example"
        XCTAssertEqual(grouping.key(.init(legacy)).client, .unassigned)
        legacy.customerId = "a"
        XCTAssertEqual(grouping.key(.init(legacy)).site, .unassigned)
        let changedLabel = record("renamed", "a", "aa", "Renamed", "New address")
        XCTAssertEqual(grouping.key(.init(changedLabel)), keys[0])
        XCTAssertEqual(grouping.groups(model.general, fields: CloudReportGrouping.Fields.init).flatMap(\.rows).count, model.general.count)
    }

    func testManuallyEnteredCustomerIsAGroupLabelAndNeverAGuessedDirectoryLink() {
        let model = archive(), grouping = CloudReportGrouping(model)
        var first = record("manual-a", "", "")
        first.clientOrRepresentative = "Example"
        first.inspectorName = "Do not group by me"
        var second = record("manual-b", "", "")
        second.clientOrRepresentative = " example "
        XCTAssertEqual(grouping.key(.init(first)), grouping.key(.init(second)))
        XCTAssertEqual(grouping.key(.init(first)).client, .manual("example"))
        XCTAssertNotEqual(grouping.key(.init(first)), grouping.key(.init(model.general[0])))
        XCTAssertTrue(grouping.clientLabel(.manual("example"), sample: .init(first), language: "en").hasPrefix("Example"))
        second.clientOrRepresentative = ""
        second.inspectorName = "Example"
        XCTAssertEqual(grouping.key(.init(second)).client, .unassigned)
        second.customerId = "b"
        second.siteId = "bb"
        XCTAssertEqual(grouping.key(.init(second)), grouping.key(.init(model.general[1])))
    }

    func testScopeDependenciesDoNotLeakOtherClientsAndNeverOverwrite() throws {
        var source = archive()
        source.settings.inspectorName = "Draft dependency"
        var template = record("template", "a", "aa")
        template.templateName = "Do not include"
        source.general.append(template)
        var old = InspectionReport()
        old.id = "older"
        old.customerId = "a"
        old.siteId = "aa"
        source.waterproofing.append(old)
        let group = CloudReportGrouping(source).key(.init(source.general[0]))
        let selected = try CloudScopedArchive.select(from: source, scope: .site(group))
        XCTAssertEqual(selected.general.map(\.id), ["first", "old"])
        XCTAssertEqual(selected.customers.map(\.id), ["a"])
        XCTAssertEqual(selected.sites.map(\.id), ["aa"])
        XCTAssertEqual(selected.waterproofing.map(\.id), ["older"])
        XCTAssertEqual(selected.settings, AppSettings())
        XCTAssertEqual(source.general[0].customerId, "a")
        XCTAssertEqual(try CloudScopedArchive.select(from: source, scope: .client(.registered("a"))).general.count, 4)
        XCTAssertEqual(try CloudScopedArchive.select(from: source, scope: .all).general.count, 6)

        var destination = LocalArchive()
        destination.settings.inspectorName = "Existing settings"
        destination.general = [source.general[1]]
        let added = try CloudScopedArchive.merged(selected, into: destination)
        XCTAssertEqual(added.general.map(\.id), ["other-client", "first", "old"])
        XCTAssertEqual(added.settings, destination.settings)
        XCTAssertEqual(try CloudScopedArchive.merged(selected, into: added).general, added.general)
        var conflicting = added
        conflicting.general[1].summary = "Existing edited copy"
        XCTAssertThrowsError(try CloudScopedArchive.merged(selected, into: conflicting))
        XCTAssertEqual(conflicting.general[1].summary, "Existing edited copy")
    }

    func testScopedArchiveUsesVersionOldReadersRejectAndIsNeverAFullRestore() throws {
        let model = archive(), group = CloudReportGrouping(model).key(.init(model.general[0]))
        let selected = try CloudScopedArchive.select(from: model, scope: .site(group))
        let backup = PrivateBackup(version: 4, archive: selected, images: [:], pdfs: [:], scope: .site(group), attachmentChecksums: [:])
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("group.json")
        try JSONEncoder().encode(backup).write(to: url)
        struct LegacyHeader: Decodable { let version: Int }
        XCTAssertFalse([1, 2, 3].contains(try JSONDecoder().decode(LegacyHeader.self, from: Data(contentsOf: url)).version))
        XCTAssertTrue(try PrivateBackup.read(url).isScoped)
        let relabeled = PrivateBackup(version: 3, archive: selected, images: [:], pdfs: [:], scope: .site(group), attachmentChecksums: [:])
        try JSONEncoder().encode(relabeled).write(to: url)
        XCTAssertThrowsError(try PrivateBackup.read(url))
        let full = PrivateBackup(version: 3, archive: model, images: [:], pdfs: [:], attachmentChecksums: [:])
        try JSONEncoder().encode(full).write(to: url)
        XCTAssertFalse(try PrivateBackup.read(url).isScoped)
    }
}
