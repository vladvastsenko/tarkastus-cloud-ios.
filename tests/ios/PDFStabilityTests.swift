import XCTest
import PDFKit
import UIKit
@testable import TarkastusCloud

final class PDFStabilityTests: XCTestCase {
    @MainActor func testActualReportPaginationAndEmptyFields() throws {
        var report=GeneralInspectionReport()
        report.pdfLanguage="ru"
        report.pdfPaper="A4"
        report.siteName="OBJECTZEBRA Кирпич Проверка Ελληνικά Šķūnis"
        report.customerName="  "
        report.inspectorPhone=""
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        var tokens: [String] = []
        for index in 0..<180 {
            let first = String(alphabet[index / 26])
            let second = String(alphabet[index % 26])
            let token = "OBSERVATION" + first + second + "ZEBRA"
            tokens.append(token)
        }
        let observations = tokens.map { $0 + " checked observation" }.joined(separator: "\n") + "\nENDZEBRA"
        report.generalObservations = observations
        report.customSections=[
            CloudCustomSection(title:"UNUSEDSECTIONZEBRA",fields:[CloudCustomField(label:"UNUSEDFIELDZEBRA",value:" ")]),
            CloudCustomSection(title:"MEASUREMENTSZEBRA",fields:[
                CloudCustomField(label:"ZEROZEBRA",kind:.number,value:"0"),
                CloudCustomField(label:"TABLEZEBRA",kind:.table,optionText:"COLUMNALPHAZEBRA\nUNUSEDCOLUMNZEBRA\nCOLUMNGAMMAZEBRA",rows:[["0","","yes"],[" ","",""]])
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
        let compact = String(text.filter { !$0.isWhitespace })
        for word in ["Кирпич", "Проверка", "Ελληνικά", "Šķūnis"] {
            XCTAssertTrue(compact.precomposedStringWithCanonicalMapping.contains(word), "Multilingual PDF text lost: " + word)
        }
        let missing = tokens.filter { !compact.contains($0) }
        XCTAssertTrue(missing.isEmpty, "Lost observation lines: " + missing.joined(separator: ", "))
        XCTAssertTrue(compact.contains("OBJECTZEBRA"))
        XCTAssertTrue(compact.contains("ENDZEBRA"))
        XCTAssertTrue(compact.contains("ZEROZEBRA"))
        XCTAssertTrue(compact.contains("COLUMNALPHAZEBRA"))
        XCTAssertTrue(compact.contains("COLUMNGAMMAZEBRA"))
        XCTAssertFalse(compact.contains("UNUSEDSECTIONZEBRA"))
        XCTAssertFalse(compact.contains("UNUSEDFIELDZEBRA"))
        XCTAssertFalse(compact.contains("UNUSEDCOLUMNZEBRA"))
        XCTAssertTrue(text.contains("Протокол"))
        let bounds=try XCTUnwrap(pdf.page(at:0)).bounds(for:.mediaBox)
        XCTAssertEqual(bounds.width,595,accuracy:2)
        XCTAssertEqual(bounds.height,842,accuracy:2)
    }
}
