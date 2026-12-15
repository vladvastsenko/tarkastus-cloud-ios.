import Foundation

// Stable IDs match the general-purpose Android Cloud presets.
// Optional storage permits decoding archives created before report types were introduced.
enum UniversalReportType: String, CaseIterable, Identifiable {
    case inspection, defects, handover, warranty, visit, supervision, custom, freeform
    var id: String { rawValue }
    func title(language: String) -> String {
        let languages = ["fi", "en", "sv", "nb", "da", "et", "lv", "lt", "ru", "de", "fr", "es", "it", "pl"]
        let titles: [UniversalReportType: [String]] = [
            .inspection: ["Tarkastuspöytäkirja", "Inspection report", "Besiktningsprotokoll", "Befaringsrapport", "Inspektionsrapport", "Ülevaatusakt", "Pārbaudes akts", "Patikros aktas", "Протокол осмотра", "Prüfbericht","Rapport d’inspection","Informe de inspección","Rapporto di ispezione","Protokół kontroli"],
            .defects: ["Virhe- ja puuteluettelo", "Defects and deficiencies list", "Fel- och bristlista", "Feil- og mangelliste", "Fejl- og mangelliste", "Puuduste nimekiri", "Defektu saraksts", "Defektų sąrašas", "Перечень дефектов", "Mängelliste","Liste des défauts et réserves","Lista de defectos y deficiencias","Elenco di difetti e carenze","Lista usterek i braków"],
            .handover: ["Vastaanottotarkastus", "Handover inspection", "Slutbesiktning", "Overtakelsesbefaring", "Afleveringsforretning", "Vastuvõtuakt", "Pieņemšanas pārbaude", "Priėmimo patikra", "Приёмочная проверка", "Abnahmeprüfung","Inspection de réception","Inspección de recepción","Ispezione di consegna","Kontrola odbiorowa"],
            .warranty: ["Takuutarkastus", "Warranty inspection", "Garantibesiktning", "Garantibefaring", "Garantieftersyn", "Garantiikontroll", "Garantijas pārbaude", "Garantinė patikra", "Гарантийная проверка", "Gewährleistungsprüfung","Inspection de garantie","Inspección de garantía","Ispezione in garanzia","Kontrola gwarancyjna"],
            .visit: ["Työmaakäyntiraportti", "Site visit report", "Byggplatsbesöksrapport", "Byggeplassrapport", "Byggepladsrapport", "Objekti külastuse aruanne", "Objekta apmeklējuma pārskats", "Objekto vizito ataskaita", "Отчёт о посещении объекта", "Baustellenbesuchsbericht","Rapport de visite de chantier","Informe de visita de obra","Rapporto di visita al cantiere","Raport z wizyty na budowie"],
            .supervision: ["Valvontapöytäkirja", "Supervision report", "Kontrollprotokoll", "Kontrollrapport", "Kontrolrapport", "Järelevalveakt", "Uzraudzības protokols", "Priežiūros protokolas", "Протокол строительного контроля", "Überwachungsbericht","Rapport de suivi","Informe de supervisión","Rapporto di supervisione","Protokół nadzoru"],
            .custom: ["Oma raportti", "Custom report", "Egen rapport", "Egen rapport", "Egen rapport", "Oma aruanne", "Pielāgots pārskats", "Individuali ataskaita", "Собственный отчёт", "Individueller Bericht","Rapport personnalisé","Informe personalizado","Rapporto personalizzato","Raport niestandardowy"],
            .freeform: ["Vapaamuotoinen asiakirja", "Free-form document", "Dokument i fri form", "Dokument i fri form", "Dokument i fri form", "Vabas vormis dokument", "Brīvas formas dokuments", "Laisvos formos dokumentas", "Свободная форма документа", "Freiformdokument","Document de forme libre","Documento de formato libre","Documento a formato libero","Dokument o dowolnej formie"]
        ]
        let index = languages.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 1
        return titles[self]?[index] ?? rawValue
    }
}

struct GeneralInspectionReport: Codable, Equatable {
    var reportType: String? = nil
    var documentTitle: String? = nil
    var pdfPaper: String? = nil
    var pdfPhotosPerPage: Int? = nil
    var resolvedPaper: CloudPDFPaper { CloudPDFPaper(rawValue: pdfPaper ?? "") ?? CloudPDFOptions.defaultPaper }
    var resolvedPhotoCount: Int { CloudPDFOptions.photoCounts.contains(pdfPhotosPerPage ?? 0) ? (pdfPhotosPerPage ?? 4) : CloudPDFOptions.defaultCount }
    var customSections: [CloudCustomSection]? = nil
    var planPages: [CloudPlanPage]? = nil
    var numberedPins: [CloudNumberedPin] {
        observations.enumerated().compactMap { index, observation in
            guard let pin = observation.planPin, pin.valid else { return nil }
            return CloudNumberedPin(number: index + 1, pin: pin)
        }
    }
    var useSharedSettings: Bool? = nil
    var kind: UniversalReportType { UniversalReportType(rawValue: reportType ?? "") ?? .inspection }
    var includesSharedSettings: Bool { (kind != .freeform && kind != .custom) || useSharedSettings == true }
    var customRequiredFieldsFilled: Bool { (customSections ?? []).flatMap(\.fields).allSatisfy { !$0.required || $0.isFilled } }
    func title(language: String) -> String {
        let custom = (documentTitle ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return custom.isEmpty ? kind.title(language: language) : custom
    }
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
    var planPin: CloudPlanPin? = nil
    var id: String = UUID().uuidString.lowercased()
    var location: String = ""
    var description: String = ""
    var recommendedAction: String = ""
    var photos: [GeneralReportPhoto] = []
}

struct GeneralReportPhoto: Codable, Equatable {
    var category: String? = nil
    var id: String = UUID().uuidString.lowercased()
    var filePath: String
    var caption: String = ""
    var annotatedPath: String = ""
}



// Small shared UI vocabulary for the existing nine locales; no implicit translation
// of the author's titles, field names or values.
enum UniversalEditorLabel {
    case title, settings, fields, fieldName, fieldValue, addField, remove, fieldHeading
    func text(_ language: String) -> String {
        let languages = ["fi", "en", "sv", "nb", "da", "et", "lv", "lt", "ru", "de", "fr", "es", "it", "pl"]
        let index = languages.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 1
        let values: [String]
        switch self {
        case .title: values = ["Asiakirjan otsikko", "Document title", "Dokumentets titel", "Dokumenttittel", "Dokumenttitel", "Dokumendi pealkiri", "Dokumenta nosaukums", "Dokumento pavadinimas", "Название документа", "Dokumenttitel","Titre du document","Título del documento","Titolo del documento","Tytuł dokumentu"]
        case .settings: values = ["Käytä asetuksia", "Use settings", "Använd inställningar", "Bruk innstillinger", "Brug indstillinger", "Kasuta seadeid", "Izmantot iestatījumus", "Naudoti nustatymus", "Использовать настройки", "Einstellungen verwenden","Utiliser les paramètres","Usar ajustes","Usa impostazioni","Użyj ustawień"]
        case .fields: values = ["Omat lisäkentät", "Custom fields", "Egna fält", "Egne felt", "Egne felter", "Oma väljad", "Pielāgotie lauki", "Pasirinktiniai laukai", "Собственные поля", "Benutzerdefinierte Felder","Champs personnalisés","Campos personalizados","Campi personalizzati","Pola własne"]
        case .fieldName: values = ["Kentän nimi", "Field name", "Fältnamn", "Feltnavn", "Feltnavn", "Välja nimi", "Lauka nosaukums", "Lauko pavadinimas", "Название поля", "Feldname","Nom du champ","Nombre del campo","Nome del campo","Nazwa pola"]
        case .fieldValue: values = ["Arvo", "Value", "Värde", "Verdi", "Værdi", "Väärtus", "Vērtība", "Reikšmė", "Значение", "Wert","Valeur","Valor","Valore","Wartość"]
        case .addField: values = ["Lisää kenttä", "Add field", "Lägg till fält", "Legg til felt", "Tilføj felt", "Lisa väli", "Pievienot lauku", "Pridėti lauką", "Добавить поле", "Feld hinzufügen","Ajouter un champ","Añadir campo","Aggiungi campo","Dodaj pole"]
        case .remove: values = ["Poista", "Delete", "Ta bort", "Slett", "Slet", "Kustuta", "Dzēst", "Pašalinti", "Удалить", "Löschen","Supprimer","Eliminar","Elimina","Usuń"]
        case .fieldHeading: values = ["PDF-otsikko", "PDF section title", "PDF-avsnittets titel", "PDF-seksjonstittel", "PDF-afsnitstitel", "PDF-jaotise pealkiri", "PDF sadaļas nosaukums", "PDF skyriaus pavadinimas", "Заголовок раздела PDF", "PDF-Abschnittsüberschrift","Titre de section PDF","Título de sección PDF","Titolo della sezione PDF","Tytuł sekcji PDF"]
        }
        return values[index]
    }
}
