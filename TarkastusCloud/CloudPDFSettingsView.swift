import SwiftUI
import PDFKit

struct CloudPDFSettingsView: View {
    let language: String
    @AppStorage(CloudPDFOptions.paperKey) private var paper = CloudPDFPaper.a4.rawValue
    @AppStorage(CloudPDFOptions.countKey) private var count = 4
    @AppStorage(CloudPDFOptions.qualityKey) private var quality = CloudPDFQuality.ordinary.rawValue
    var body: some View {
        Form {
            Picker(CloudPDFWords.paper(language), selection: $paper) {
                ForEach(CloudPDFPaper.allCases) { Text($0.rawValue).tag($0.rawValue) }
            }
            Picker(CloudPDFWords.count(language), selection: $count) {
                ForEach(CloudPDFOptions.photoCounts, id: \.self) { Text(String($0)).tag($0) }
            }
            Picker(CloudPDFWords.quality(language), selection: $quality) {
                ForEach(CloudPDFQuality.allCases) { Text($0.title(language)).tag($0.rawValue) }
            }
        }.navigationTitle(CloudPDFWords.settings(language))
    }
}
struct CloudPDFPreviewItem: Identifiable {
    var id: URL { url }
    let url: URL
}
struct CloudPDFPreview: View {
    let url: URL
    let language: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            CloudPDFKitView(url: url)
                .navigationTitle(CloudPDFWords.preview(language))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } } }
        }
        .onDisappear { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
    }
}
private struct CloudPDFKitView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.displayDirection = .vertical
        v.document = PDFDocument(url: url)
        return v
    }
    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url { uiView.document = PDFDocument(url: url) }
    }
}
