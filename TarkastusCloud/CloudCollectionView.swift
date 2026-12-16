import SwiftUI
import PDFKit
import UIKit

struct CloudCollectionView: View {
    @EnvironmentObject private var store: LocalReportStore
    @EnvironmentObject private var premium: CloudPremium
    @EnvironmentObject private var network: CloudNetwork
    @EnvironmentObject private var ads: CloudAds
    let language: String
    @State private var selected = Set<String>()
    @State private var grouped = true
    @State private var pdfLanguage = ""
    @State private var output: URL?
    @State private var error: String?
    private var reports: [GeneralInspectionReport] { store.archive.general.filter { $0.templateName.isEmpty } }
    private var chosen: [GeneralInspectionReport] { reports.filter { selected.contains($0.id) } }
    private var grouping: CloudReportGrouping { CloudReportGrouping(store.archive) }
    private func key(_ report: GeneralInspectionReport) -> CloudReportGroupKey { grouping.key(.init(report)) }
    private var siteKey: CloudReportGroupKey? { chosen.first.map(key) }
    private func eligible(_ report: GeneralInspectionReport) -> Bool {
        let current = key(report)
        guard current.site != .unassigned else { return false }
        if case .manual(_, let address) = current.site, address.isEmpty || current.client == .unassigned { return false }
        return siteKey.map { $0 == current } ?? true
    }
    var body: some View {
        List {
            Text(CloudCollectionWords.instruction(language)).font(.footnote)
            Picker("PDF language", selection: $pdfLanguage) {
                ForEach(AppLanguage.allCases) { item in Text(item.name).tag(item.rawValue) }
            }
            .onChange(of: pdfLanguage) { _ in output = nil }
            CloudReportGroupingPicker(grouped: $grouped, language: language)
            Text(CloudGroupWords.text(.count, language) + ": " + String(chosen.count))
                .accessibilityIdentifier("combined-selected-count")
            CloudGroupedReports(values: reports, itemID: \.id, grouping: grouping,
                                grouped: grouped, language: language, fields: CloudReportGrouping.Fields.init) { report in
                Button {
                    if selected.contains(report.id) { selected.remove(report.id) }
                    else { selected.insert(report.id) }
                    output = nil
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(report.title(language: language))
                            Text([report.siteName, report.siteAddress, report.createdAt].filter { !$0.isEmpty }.joined(separator: " · ")).font(.caption)
                        }
                        Spacer()
                        Image(systemName: selected.contains(report.id) ? "checkmark.circle.fill" : "circle")
                    }
                }
                .disabled(!selected.contains(report.id) && !eligible(report))
                .accessibilityIdentifier("combined-report-" + report.id)
            }
            Button("Luo PDF") { create() }
                .disabled(chosen.count < 2 || !store.isAvailable || (!premium.hasPremium && network.status != .online))
            if let output {
                NavigationLink(CloudPDFWords.preview(language)) { PDFPreview(url: output) }
                ShareLink(item: output) { Label("Jaa PDF", systemImage: "square.and.arrow.up") }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(CloudCollectionWords.title(language))
            .onAppear { if pdfLanguage.isEmpty { pdfLanguage = language } }
    }
    private func create() {
        output = nil; error = nil
        do {
            let records = chosen
            guard records.count >= 2, records.count <= 100,
                  records.allSatisfy(eligible),
                  Set(records.map(key)).count == 1,
                  records.allSatisfy(\.customRequiredFieldsFilled),
                  premium.hasPremium || network.status == .online else { throw CocoaError(.fileReadCorruptFile) }
            let merged = PDFDocument()
            var counts: [Int] = []
            let exportLanguage = pdfLanguage.isEmpty ? language : pdfLanguage
            for record in records {
                var report = record
                report.pdfLanguage = exportLanguage
                let url = try ReportPDF.export(report, preview: true)
                defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
                guard let source = PDFDocument(url: url), !source.isLocked,
                      source.pageCount > 0, merged.pageCount + source.pageCount <= 500 else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                counts.append(source.pageCount)
                for index in 0..<source.pageCount {
                    guard let page = source.page(at: index)?.copy() as? PDFPage else { throw CocoaError(.fileReadCorruptFile) }
                    merged.insert(page, at: merged.pageCount)
                }
            }
            let front = try frontMatter(records: records, counts: counts, language: exportLanguage)
            guard merged.pageCount + front.pageCount <= 500 else { throw CocoaError(.fileWriteOutOfSpace) }
            for i in 0..<front.pageCount {
                guard let page = front.page(at: i)?.copy() as? PDFPage else { throw CocoaError(.fileReadCorruptFile) }
                merged.insert(page, at: i)
            }
            guard let data = merged.dataRepresentation(), data.count <= 100 * 1024 * 1024,
                  let verified = PDFDocument(data: data), verified.pageCount == merged.pageCount else {
                throw CocoaError(.fileWriteOutOfSpace)
            }
            let site = records[0].siteName.isEmpty ? records[0].siteAddress : records[0].siteName
            output = try CloudPDFExchangePolicy.storeSnapshot(data, name: CloudCollectionWords.title(exportLanguage) + "_" + site, directory: PDFArchive.directory())
            ads.recordExport(premium: premium, network: network)
        } catch { self.error = AppMessage.error(error, fallback: "Local file operation failed.") }
    }
    private func frontMatter(records: [GeneralInspectionReport], counts: [Int], language: String) throws -> PDFDocument {
        guard let first = records.first, counts.count == records.count,
              let starts = CloudCollectionPagination.startPages(counts) else { throw CocoaError(.fileReadCorruptFile) }
        let bounds = CloudPDFPaper.a4.bounds
        let frontCount = CloudCollectionPagination.frontPages(records.count)
        let total = frontCount + counts.reduce(0, +)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            func write(_ value: String, _ rect: CGRect, size: CGFloat, bold: Bool = false) {
                let style = NSMutableParagraphStyle()
                style.lineBreakMode = .byTruncatingTail
                (value as NSString).draw(in: rect, withAttributes: [
                    .font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size),
                    .foregroundColor: UIColor.black, .paragraphStyle: style
                ])
            }
            func footer(_ page: Int) {
                write("\(page)/\(total)", CGRect(x: bounds.width - 90, y: bounds.height - 42, width: 60, height: 24), size: 10)
            }
            context.beginPage()
            write(CloudCollectionWords.title(language), CGRect(x: 44, y: 120, width: bounds.width - 88, height: 90), size: 28, bold: true)
            write([first.customerName, first.siteName, first.siteAddress].filter { !$0.isEmpty }.joined(separator: "\n"), CGRect(x: 44, y: 240, width: bounds.width - 88, height: 190), size: 18)
            footer(1)
            for pageIndex in 0..<(frontCount - 1) {
                context.beginPage()
                write(CloudCollectionWords.contents(language), CGRect(x: 44, y: 44, width: bounds.width - 88, height: 44), size: 24, bold: true)
                let start = pageIndex * CloudCollectionPagination.rowsPerPage
                let end = min(records.count, start + CloudCollectionPagination.rowsPerPage)
                for i in start..<end {
                    let y = CGFloat(105 + (i - start) * 31)
                    write("\(i + 1). " + records[i].title(language: language), CGRect(x: 44, y: y, width: bounds.width - 160, height: 26), size: 12)
                    write(String(starts[i]), CGRect(x: bounds.width - 96, y: y, width: 52, height: 26), size: 12, bold: true)
                }
                footer(pageIndex + 2)
            }
        }
        guard let pdf = PDFDocument(data: data), pdf.pageCount == frontCount else { throw CocoaError(.fileReadCorruptFile) }
        return pdf
    }
}
