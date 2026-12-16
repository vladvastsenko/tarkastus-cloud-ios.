import Foundation
import PDFKit
import UIKit
import XCTest
@testable import TarkastusCloud

final class CloudPlanPhotoPinTests: XCTestCase {
    private func fixture() -> GeneralInspectionReport {
        let first = CloudPlanPage(id: "first", title: "First plan", page: 0, imagePath: "first.png")
        let second = CloudPlanPage(id: "second", title: "Second plan", page: 1, imagePath: "second.png")
        let observationPin = CloudPlanPin(pageID: first.id, x: 0.1, y: 0.2)
        let photoPin = CloudPlanPin(pageID: second.id, x: 0.9, y: 0.8)
        return GeneralInspectionReport(planPages: [first, second], observations: [
            InspectionObservation(planPin: observationPin, photos: [
                GeneralReportPhoto(filePath: "first-photo.png", caption: "One"),
                GeneralReportPhoto(planPin: photoPin, filePath: "second-photo.png", caption: "Evidence", annotatedPath: "marked.png")
            ])
        ])
    }

    func testOldPhotosAndStableMarkerOwnership() throws {
        let old = Data(#"{"id":"old","caption":"","filePath":"old.jpg","annotatedPath":""}"#.utf8)
        XCTAssertNil(try JSONDecoder().decode(GeneralReportPhoto.self, from: old).planPin)
        let original = fixture()
        let bytes = try JSONEncoder().encode(original)
        var copy = try JSONDecoder().decode(GeneralInspectionReport.self, from: bytes)
        XCTAssertEqual(copy.numberedPins.map(\.label), ["1", "1.2"])
        copy.observations[0].photos.removeFirst()
        XCTAssertEqual(copy.numberedPins.map(\.label), ["1", "1.1"])
        copy.planPages?.removeAll { $0.id == "second" }
        XCTAssertEqual(copy.numberedPins.map(\.label), ["1"])
        copy.clearPins(on: "second")
        XCTAssertNil(copy.observations[0].photos[0].planPin)
        XCTAssertEqual(copy.observations[0].photos[0].annotatedPath, "marked.png")
        XCTAssertEqual(original.numberedPins.map(\.label), ["1", "1.2"])
    }

    @MainActor func testActualPDFUsesPhotoOrdinalAcrossCategories() throws {
        let png = try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 200, height: 150)).image { r in
            UIColor.lightGray.setFill()
            r.fill(CGRect(x: 0, y: 0, width: 200, height: 150))
        }.pngData())
        let path = try PhotoFiles.savePNG(png, prefix: "plan_")
        defer { try? FileManager.default.removeItem(at: PhotoFiles.directory.appendingPathComponent(path)) }
        var report = fixture()
        report.pdfLanguage = "en"
        for i in report.planPages!.indices { report.planPages![i].imagePath = path }
        for i in report.observations[0].photos.indices {
            report.observations[0].photos[i].filePath = path
            report.observations[0].photos[i].annotatedPath = ""
        }
        report.observations[0].photos[1].category = "before"
        let url = try ReportPDF.export(report, preview: true)
        defer { try? FileManager.default.removeItem(at: url) }
        let doc = try XCTUnwrap(PDFDocument(url: url))
        let text = (0..<doc.pageCount).compactMap { doc.page(at: $0)?.string }.joined(separator: "\n")
        XCTAssertGreaterThanOrEqual(text.components(separatedBy: "#1.2").count - 1, 2)
        XCTAssertTrue(text.contains("Evidence"))
        XCTAssertTrue(text.contains("Second plan"))
    }
}
