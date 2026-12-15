import SwiftUI
import UniformTypeIdentifiers

struct CloudTemplateTransferView: View {
    @EnvironmentObject private var store: LocalReportStore
    let language: String
    @State private var importing = false
    @State private var exported: URL?
    @State private var notice = ""
    private var templates: [GeneralInspectionReport] {
        store.archive.general.filter { $0.kind == .custom && !$0.templateName.isEmpty && $0.customSections != nil }
    }
    private var importLabel: String {
        CloudCustomWords.pick(language, ["Import templates","Tuo mallipohjat","Importera mallar","Importer maler","Importér skabeloner","Impordi mallid","Importēt veidnes","Importuoti šablonus","Импорт шаблонов","Vorlagen importieren","Importer des modèles","Importar plantillas","Importa modelli","Importuj szablony","Sjablonen importeren","Importar modelos","Importovat šablony","Importovať šablóny","Sablonok importálása","Importă șabloane","Импортирай шаблони","Uvezi predloške","Uvozi predloge","Εισαγωγή προτύπων","Імпортувати шаблони"])
    }
    private var exportLabel: String {
        CloudCustomWords.pick(language, ["Export templates","Vie mallipohjat","Exportera mallar","Eksporter maler","Eksportér skabeloner","Ekspordi mallid","Eksportēt veidnes","Eksportuoti šablonus","Экспорт шаблонов","Vorlagen exportieren","Exporter les modèles","Exportar plantillas","Esporta modelli","Eksportuj szablony","Sjablonen exporteren","Exportar modelos","Exportovat šablony","Exportovať šablóny","Sablonok exportálása","Exportă șabloane","Експортирай шаблони","Izvezi predloške","Izvozi predloge","Εξαγωγή προτύπων","Експортувати шаблони"])
    }
    var body: some View {
        Button(importLabel) { importing = true }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    let accessed = url.startAccessingSecurityScopedResource()
                    defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                    let handle = try FileHandle(forReadingFrom: url)
                    defer { try? handle.close() }
                    let bytes = try handle.read(upToCount: CloudTemplateExchange.maximumBytes + 1) ?? Data()
                    let exchange = try CloudTemplateExchange.decode(bytes)
                    // Validate all conversions before writing any templates.
                    let reports = try exchange.templates.map { template -> GeneralInspectionReport in
                        var report = GeneralInspectionReport(reportType: UniversalReportType.custom.rawValue)
                        report.documentTitle = template.title
                        report.templateName = template.title
                        report.customSections = try CloudTemplateExchange.localSections(template)
                        report.useSharedSettings = true
                        return report
                    }
                    var saved = 0
                    for report in reports {
                        guard store.save(report) else { break }
                        saved += 1
                    }
                    notice = "\(saved) / \(reports.count)"
                } catch {
                    store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.")
                }
            }
        Button(exportLabel) {
            do {
                let wire = CloudTemplateExchange(templates: templates.map {
                    CloudTemplateExchange.makeTemplate(id: $0.id, title: $0.templateName, sections: $0.customSections ?? [])
                })
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let url = folder.appendingPathComponent("TarkastusCloud_templates.json")
                try wire.encode().write(to: url, options: [.atomic, .completeFileProtection])
                exported = url
            } catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
        }.disabled(templates.isEmpty)
        if let exported { ShareLink(item: exported) { Text(exportLabel) } }
        if !notice.isEmpty { Text(notice).font(.caption) }
    }
}
