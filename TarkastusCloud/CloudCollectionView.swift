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
    @State private var output: URL?
    @State private var error: String?
    private var reports: [GeneralInspectionReport] { store.archive.general.filter { $0.templateName.isEmpty } }
    private var chosen: [GeneralInspectionReport] { reports.filter { selected.contains($0.id) } }
    private var siteKey: CloudCollectionPolicy.Key? { chosen.first.map(CloudCollectionPolicy.key) }
    var body: some View {
        List {
            Text(CloudCollectionWords.instruction(language)).font(.footnote)
            ForEach(reports, id: \.id) { report in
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
                .disabled(siteKey.map { $0 != CloudCollectionPolicy.key(report) } ?? false)
            }
            Button("Luo PDF") { create() }
                .disabled(chosen.count < 2 || !store.isAvailable || (!premium.hasPremium && network.status != .online))
            if let output {
                NavigationLink(CloudPDFWords.preview(language)) { PDFPreview(url: output) }
                ShareLink(item: output) { Label("Jaa PDF", systemImage: "square.and.arrow.up") }
            }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(CloudCollectionWords.title(language))
    }
    private func create() {
        output = nil; error = nil
        do {
            let records = chosen
            guard records.count >= 2, records.count <= 100,
                  Set(records.map(CloudCollectionPolicy.key)).count == 1,
                  records.allSatisfy(\.customRequiredFieldsFilled),
                  premium.hasPremium || network.status == .online else { throw CocoaError(.fileReadCorruptFile) }
            let merged = PDFDocument()
            for report in records {
                let url = try ReportPDF.export(report, preview: true)
                defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
                guard let source = PDFDocument(url: url), !source.isLocked,
                      source.pageCount > 0, merged.pageCount + source.pageCount <= 500 else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                for index in 0..<source.pageCount {
                    guard let page = source.page(at: index)?.copy() as? PDFPage else { throw CocoaError(.fileReadCorruptFile) }
                    merged.insert(page, at: merged.pageCount)
                }
            }
            guard let data = merged.dataRepresentation(), data.count <= 100 * 1024 * 1024,
                  let verified = PDFDocument(data: data), verified.pageCount == merged.pageCount else {
                throw CocoaError(.fileWriteOutOfSpace)
            }
            let site = records[0].siteName.isEmpty ? records[0].siteAddress : records[0].siteName
            output = try CloudPDFExchangePolicy.storeSnapshot(data, name: CloudCollectionWords.title(language) + "_" + site, directory: PDFArchive.directory())
            ads.recordExport(premium: premium, network: network)
        } catch { self.error = AppMessage.error(error, fallback: "Local file operation failed.") }
    }
}
