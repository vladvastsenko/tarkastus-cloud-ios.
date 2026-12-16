import Combine
import Foundation
import XCTest
@testable import TarkastusCloud

final class CloudEditorPersistenceTests: XCTestCase {
    @MainActor func testTypingSavesImmediatelyWithoutInvalidatingNavigation() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalReportStore(directory: directory)
        var notifications = 0
        let observation = store.objectWillChange.sink { _ in notifications += 1 }
        defer { observation.cancel() }
        var report = GeneralInspectionReport(reportType: UniversalReportType.inspection.rawValue)
        for word in ["C", "Cloud", "Cloud inspection"] {
            report.documentTitle = word
            XCTAssertTrue(store.save(report, notify: false))
            XCTAssertEqual(LocalReportStore(directory: directory).archive.general.first?.documentTitle, word)
        }
        XCTAssertEqual(store.archive.general.count, 1)
        XCTAssertEqual(notifications, 0)
        store.refreshArchiveView()
        XCTAssertEqual(notifications, 1)
        var other = GeneralInspectionReport(reportType: UniversalReportType.visit.rawValue)
        other.documentTitle = "Another report saved while the editor was open"
        XCTAssertTrue(store.save(other))
        XCTAssertEqual(notifications, 2)
        report.documentTitle = "Final edit"
        XCTAssertTrue(store.save(report, notify: false))
        XCTAssertEqual(notifications, 2)
        let reopened = LocalReportStore(directory: directory)
        XCTAssertEqual(reopened.archive.general.count, 2)
        XCTAssertEqual(reopened.archive.general.first { $0.id == report.id }?.documentTitle, "Final edit")
        XCTAssertEqual(reopened.archive.general.first { $0.id == other.id }?.documentTitle, other.documentTitle)
    }
}
