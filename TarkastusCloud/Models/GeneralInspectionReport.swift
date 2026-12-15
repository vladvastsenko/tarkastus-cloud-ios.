import Foundation

// Stable IDs match the general-purpose Android Cloud presets.
// Optional storage permits decoding archives created before report types were introduced.
enum UniversalReportType: String, CaseIterable, Identifiable {
    case inspection, defects, handover, warranty, visit, supervision
    var id: String { rawValue }
    func title(language: String) -> String {
        let languages = ["fi", "en", "sv", "nb", "da", "et", "lv", "lt", "ru"]
        let titles: [UniversalReportType: [String]] = [
            .inspection: ["Tarkastuspöytäkirja", "Inspection report", "Besiktningsprotokoll", "Befaringsrapport", "Inspektionsrapport", "Ülevaatusakt", "Pārbaudes akts", "Patikros aktas", "Протокол осмотра"],
            .defects: ["Virhe- ja puuteluettelo", "Defects and deficiencies list", "Fel- och bristlista", "Feil- og mangelliste", "Fejl- og mangelliste", "Puuduste nimekiri", "Defektu saraksts", "Defektų sąrašas", "Перечень дефектов"],
            .handover: ["Vastaanottotarkastus", "Handover inspection", "Slutbesiktning", "Overtakelsesbefaring", "Afleveringsforretning", "Vastuvõtuakt", "Pieņemšanas pārbaude", "Priėmimo patikra", "Приёмочная проверка"],
            .warranty: ["Takuutarkastus", "Warranty inspection", "Garantibesiktning", "Garantibefaring", "Garantieftersyn", "Garantiikontroll", "Garantijas pārbaude", "Garantinė patikra", "Гарантийная проверка"],
            .visit: ["Työmaakäyntiraportti", "Site visit report", "Byggplatsbesöksrapport", "Byggeplassrapport", "Byggepladsrapport", "Objekti külastuse aruanne", "Objekta apmeklējuma pārskats", "Objekto vizito ataskaita", "Отчёт о посещении объекта"],
            .supervision: ["Valvontapöytäkirja", "Supervision report", "Kontrollprotokoll", "Kontrollrapport", "Kontrolrapport", "Järelevalveakt", "Uzraudzības protokols", "Priežiūros protokolas", "Протокол строительного контроля"]
        ]
        let index = languages.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 1
        return titles[self]?[index] ?? rawValue
    }
}

struct GeneralInspectionReport: Codable, Equatable {
    var reportType: String? = nil
    var kind: UniversalReportType { UniversalReportType(rawValue: reportType ?? "") ?? .inspection }
    var id: String = UUID().uuidString.lowercased()
    var createdAt: String = ReportDate.today
    var folderPath: String = ""
    var pdfLanguage: String = ""
    var customerId: String = ""
    var siteId: String = ""
    var customerName: String = ""
    var customerBusinessId: String = ""
    var customerAddress: String = ""
    var customerPostalCode: String = ""
    var customerCity: String = ""
    var siteName: String = ""
    var headerText: String = ""
    var settingsSnapshotCreated: Bool = false
    var templateName: String = ""
    var siteAddress: String = ""
    var clientOrRepresentative: String = ""
    var clientPhone: String = ""
    var clientEmail: String = ""
    var purposeAndScope: String = ""
    var generalObservations: String = ""
    var customFieldsTitle: String = "OMAT LISÄKENTÄT"
    var customFields: [CustomReportField] = []
    var observations: [InspectionObservation] = []
    var summary: String = ""
    var inspectorName: String = ""
    var inspectorCertificateNumber: String = ""
    var inspectorPhone: String = ""
    var inspectorEmail: String = ""
    var inspectionDate: String = ReportDate.today
    var signatureStrokes: [SignatureStroke] = []
    var signatureImagePath: String = ""
    var logoPath: String = ""
    var footerText: String = ""
}

struct CustomReportField: Codable, Equatable {
    var id: String = UUID().uuidString.lowercased()
    var label: String = ""
    var value: String = ""
    var sourceDefinitionId: String = ""
}

struct InspectionObservation: Codable, Equatable {
    var id: String = UUID().uuidString.lowercased()
    var location: String = ""
    var description: String = ""
    var recommendedAction: String = ""
    var photos: [GeneralReportPhoto] = []
}

struct GeneralReportPhoto: Codable, Equatable {
    var id: String = UUID().uuidString.lowercased()
    var filePath: String
    var caption: String = ""
    var annotatedPath: String = ""
}

