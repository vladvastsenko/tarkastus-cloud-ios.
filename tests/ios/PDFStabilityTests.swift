import XCTest
import PDFKit
import UIKit
@testable import TarkastusCloud

final class PDFStabilityTests: XCTestCase {
    @MainActor func testActualReportPaginationAndEmptyFields() throws {
        var report=GeneralInspectionReport()
        report.pdfLanguage="ru"
        report.pdfPaper="A4"
        report.siteName="FIXTURE_OBJECT_82"
        report.customerName="  "
        report.inspectorPhone=""
        report.generalObservations=(0..<180).map{"FIXTURE_LINE_"+String($0)+" checked observation"}.joined(separator:"\n")+"\nFIXTURE_END_82"
        report.customSections=[
            CloudCustomSection(title:"UNUSED_SECTION_82",fields:[CloudCustomField(label:"UNUSED_FIELD_82",value:" ")]),
            CloudCustomSection(title:"MEASUREMENTS_82",fields:[
                CloudCustomField(label:"ZERO_82",kind:.number,value:"0"),
                CloudCustomField(label:"TABLE_82",kind:.table,optionText:"COL_A_82\nUNUSED_COL_82\nCOL_C_82",rows:[["0","","yes"],[" ","",""]])
            ])
        ]
        let url=try ReportPDF.export(report,preview:true)
        defer {try? FileManager.default.removeItem(at:url.deletingLastPathComponent())}
        let pdf=try XCTUnwrap(PDFDocument(url:url))
        let text=try XCTUnwrap(pdf.string)
        let generated = XCTAttachment(data:try Data(contentsOf:url),uniformTypeIdentifier:"com.adobe.pdf")
        generated.name="Cloud-generated-regression.pdf";generated.lifetime = .keepAlways;add(generated)
        let extracted = XCTAttachment(string:text)
        extracted.name="Extracted PDF text";extracted.lifetime = .keepAlways;add(extracted)
        print("Cloud PDF pages: \(pdf.pageCount), extracted text length: \(text.count), sample: \(text.prefix(300))")
        // A nonempty text layer is essential; don't accept a blank PDF.
        XCTAssertGreaterThan(text.trimmingCharacters(in:.whitespacesAndNewlines).count,100)
        XCTAssertGreaterThan(pdf.pageCount,1)
        XCTAssertTrue(text.contains("FIXTURE_OBJECT_82"))
        XCTAssertTrue(text.contains("FIXTURE_END_82"))
        XCTAssertTrue(text.contains("ZERO_82"))
        XCTAssertTrue(text.contains("COL_A_82"))
        XCTAssertTrue(text.contains("COL_C_82"))
        XCTAssertFalse(text.contains("UNUSED_SECTION_82"))
        XCTAssertFalse(text.contains("UNUSED_FIELD_82"))
        XCTAssertFalse(text.contains("UNUSED_COL_82"))
        XCTAssertTrue(text.contains("Протокол"))
        let bounds=try XCTUnwrap(pdf.page(at:0)).bounds(for:.mediaBox)
        XCTAssertEqual(bounds.width,595,accuracy:2)
        XCTAssertEqual(bounds.height,842,accuracy:2)
    }
}
