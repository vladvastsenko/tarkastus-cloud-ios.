import Foundation

// Stable IDs match the general-purpose Android Cloud presets.
// Optional storage permits decoding archives created before report types were introduced.
enum UniversalReportType: String, CaseIterable, Identifiable {
    case inspection, defects, handover, warranty, visit, supervision, custom, freeform
    var id: String { rawValue }
    func title(language: String) -> String {
        let languages = ["fi", "en", "sv", "nb", "da", "et", "lv", "lt", "ru", "de", "fr", "es", "it", "pl", "nl", "pt", "cs", "sk", "hu", "ro", "bg", "hr", "sl", "el", "uk"]
        let titles: [UniversalReportType: [String]] = [
            .inspection: ["Tarkastuspöytäkirja", "Inspection report", "Besiktningsprotokoll", "Befaringsrapport", "Inspektionsrapport", "Ülevaatusakt", "Pārbaudes akts", "Patikros aktas", "Протокол осмотра", "Prüfbericht","Rapport d’inspection","Informe de inspección","Rapporto di ispezione","Protokół kontroli","Inspectierapport","Relatório de inspeção","Kontrolní zpráva","Kontrolná správa","Ellenőrzési jelentés","Raport de inspecție","Протокол от проверка","Izvještaj o pregledu","Poročilo o pregledu","Έκθεση επιθεώρησης","Протокол огляду"],
            .defects: ["Virhe- ja puuteluettelo", "Defects and deficiencies list", "Fel- och bristlista", "Feil- og mangelliste", "Fejl- og mangelliste", "Puuduste nimekiri", "Defektu saraksts", "Defektų sąrašas", "Перечень дефектов", "Mängelliste","Liste des défauts et réserves","Lista de defectos y deficiencias","Elenco di difetti e carenze","Lista usterek i braków","Gebrekenlijst","Lista de defeitos e deficiências","Seznam vad a nedodělků","Zoznam chýb a nedostatkov","Hiba- és hiánylista","Listă de defecte și deficiențe","Списък с дефекти и недостатъци","Popis nedostataka","Seznam napak in pomanjkljivosti","Κατάλογος ελαττωμάτων και ελλείψεων","Перелік дефектів і недоліків"],
            .handover: ["Vastaanottotarkastus", "Handover inspection", "Slutbesiktning", "Overtakelsesbefaring", "Afleveringsforretning", "Vastuvõtuakt", "Pieņemšanas pārbaude", "Priėmimo patikra", "Приёмочная проверка", "Abnahmeprüfung","Inspection de réception","Inspección de recepción","Ispezione di consegna","Kontrola odbiorowa","Opleveringsinspectie","Inspeção de receção","Přejímací kontrola","Preberacia kontrola","Átadás-átvételi ellenőrzés","Inspecție de recepție","Приемателна проверка","Primopredajni pregled","Prevzemni pregled","Επιθεώρηση παράδοσης","Приймальна перевірка"],
            .warranty: ["Takuutarkastus", "Warranty inspection", "Garantibesiktning", "Garantibefaring", "Garantieftersyn", "Garantiikontroll", "Garantijas pārbaude", "Garantinė patikra", "Гарантийная проверка", "Gewährleistungsprüfung","Inspection de garantie","Inspección de garantía","Ispezione in garanzia","Kontrola gwarancyjna","Garantie-inspectie","Inspeção de garantia","Záruční kontrola","Záručná kontrola","Garanciális ellenőrzés","Inspecție în garanție","Гаранционна проверка","Jamstveni pregled","Garancijski pregled","Επιθεώρηση εγγύησης","Гарантійна перевірка"],
            .visit: ["Työmaakäyntiraportti", "Site visit report", "Byggplatsbesöksrapport", "Byggeplassrapport", "Byggepladsrapport", "Objekti külastuse aruanne", "Objekta apmeklējuma pārskats", "Objekto vizito ataskaita", "Отчёт о посещении объекта", "Baustellenbesuchsbericht","Rapport de visite de chantier","Informe de visita de obra","Rapporto di visita al cantiere","Raport z wizyty na budowie","Verslag locatiebezoek","Relatório de visita à obra","Zpráva z návštěvy stavby","Správa z návštevy stavby","Helyszíni látogatási jelentés","Raport de vizită pe șantier","Отчет от посещение на обекта","Izvještaj o obilasku gradilišta","Poročilo o obisku gradbišča","Έκθεση επίσκεψης εργοταξίου","Звіт про відвідування об’єкта"],
            .supervision: ["Valvontapöytäkirja", "Supervision report", "Kontrollprotokoll", "Kontrollrapport", "Kontrolrapport", "Järelevalveakt", "Uzraudzības protokols", "Priežiūros protokolas", "Протокол строительного контроля", "Überwachungsbericht","Rapport de suivi","Informe de supervisión","Rapporto di supervisione","Protokół nadzoru","Toezichtrapport","Relatório de supervisão","Zpráva o dozoru","Správa o dozore","Felügyeleti jelentés","Raport de supraveghere","Протокол за надзор","Izvještaj o nadzoru","Poročilo o nadzoru","Έκθεση επίβλεψης","Протокол будівельного нагляду"],
            .custom: ["Oma raportti", "Custom report", "Egen rapport", "Egen rapport", "Egen rapport", "Oma aruanne", "Pielāgots pārskats", "Individuali ataskaita", "Собственный отчёт", "Individueller Bericht","Rapport personnalisé","Informe personalizado","Rapporto personalizzato","Raport niestandardowy","Aangepast rapport","Relatório personalizado","Vlastní zpráva","Vlastná správa","Egyéni jelentés","Raport personalizat","Персонализиран отчет","Prilagođeni izvještaj","Poročilo po meri","Προσαρμοσμένη αναφορά","Власний звіт"],
            .freeform: ["Vapaamuotoinen asiakirja", "Free-form document", "Dokument i fri form", "Dokument i fri form", "Dokument i fri form", "Vabas vormis dokument", "Brīvas formas dokuments", "Laisvos formos dokumentas", "Свободная форма документа", "Freiformdokument","Document de forme libre","Documento de formato libre","Documento a formato libero","Dokument o dowolnej formie","Document in vrije vorm","Documento de formato livre","Dokument ve volném formátu","Dokument vo voľnom formáte","Szabad formátumú dokumentum","Document în format liber","Документ в свободна форма","Dokument slobodnog oblika","Dokument v prosti obliki","Έγγραφο ελεύθερης μορφής","Документ довільної форми"]
        ]
        let index = languages.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 1
        return titles[self]?[index] ?? rawValue
    }
}

struct GeneralInspectionReport: Codable, Equatable {
    var reportType: String? = nil
    var documentTitle: String? = nil
    var pdfLayout: CloudPDFLayout? = nil
    var pdfPaper: String? = nil
    var pdfPhotosPerPage: Int? = nil
    var resolvedPaper: CloudPDFPaper { CloudPDFPaper(rawValue: pdfPaper ?? "") ?? CloudPDFOptions.defaultPaper }
    var resolvedPhotoCount: Int { CloudPDFOptions.photoCounts.contains(pdfPhotosPerPage ?? 0) ? (pdfPhotosPerPage ?? 4) : CloudPDFOptions.defaultCount }
    var customSections: [CloudCustomSection]? = nil
    var planPages: [CloudPlanPage]? = nil
    func planPage(for pin: CloudPlanPin?) -> CloudPlanPage? {
        guard let pin, pin.valid else { return nil }
        return planPages?.first { $0.id == pin.pageID }
    }
    var numberedPins: [CloudNumberedPin] {
        observations.enumerated().flatMap { index, observation -> [CloudNumberedPin] in
            var pins: [CloudNumberedPin] = []
            if let pin = observation.planPin, planPage(for: pin) != nil {
                pins.append(CloudNumberedPin(number: index + 1, pin: pin))
            }
            for (photoIndex, photo) in observation.photos.enumerated() {
                if let pin = photo.planPin, planPage(for: pin) != nil {
                    pins.append(CloudNumberedPin(number: index + 1, pin: pin, photoNumber: photoIndex + 1))
                }
            }
            return pins
        }
    }
    mutating func clearPins(on pageID: String) {
        for i in observations.indices {
            if observations[i].planPin?.pageID == pageID { observations[i].planPin = nil }
            for j in observations[i].photos.indices where observations[i].photos[j].planPin?.pageID == pageID {
                observations[i].photos[j].planPin = nil
            }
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
    var planPin: CloudPlanPin? = nil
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
        let languages = ["fi", "en", "sv", "nb", "da", "et", "lv", "lt", "ru", "de", "fr", "es", "it", "pl", "nl", "pt", "cs", "sk", "hu", "ro", "bg", "hr", "sl", "el", "uk"]
        let index = languages.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 1
        let values: [String]
        switch self {
        case .title: values = ["Asiakirjan otsikko", "Document title", "Dokumentets titel", "Dokumenttittel", "Dokumenttitel", "Dokumendi pealkiri", "Dokumenta nosaukums", "Dokumento pavadinimas", "Название документа", "Dokumenttitel","Titre du document","Título del documento","Titolo del documento","Tytuł dokumentu","Documenttitel","Título do documento","Název dokumentu","Názov dokumentu","Dokumentum címe","Titlul documentului","Заглавие на документа","Naslov dokumenta","Naslov dokumenta","Τίτλος εγγράφου","Назва документа"]
        case .settings: values = ["Käytä asetuksia", "Use settings", "Använd inställningar", "Bruk innstillinger", "Brug indstillinger", "Kasuta seadeid", "Izmantot iestatījumus", "Naudoti nustatymus", "Использовать настройки", "Einstellungen verwenden","Utiliser les paramètres","Usar ajustes","Usa impostazioni","Użyj ustawień","Instellingen gebruiken","Utilizar definições","Použít nastavení","Použiť nastavenia","Beállítások használata","Utilizează setările","Използвай настройките","Koristi postavke","Uporabi nastavitve","Χρήση ρυθμίσεων","Використовувати налаштування"]
        case .fields: values = ["Omat lisäkentät", "Custom fields", "Egna fält", "Egne felt", "Egne felter", "Oma väljad", "Pielāgotie lauki", "Pasirinktiniai laukai", "Собственные поля", "Benutzerdefinierte Felder","Champs personnalisés","Campos personalizados","Campi personalizzati","Pola własne","Aangepaste velden","Campos personalizados","Vlastní pole","Vlastné polia","Egyéni mezők","Câmpuri personalizate","Персонализирани полета","Prilagođena polja","Polja po meri","Προσαρμοσμένα πεδία","Власні поля"]
        case .fieldName: values = ["Kentän nimi", "Field name", "Fältnamn", "Feltnavn", "Feltnavn", "Välja nimi", "Lauka nosaukums", "Lauko pavadinimas", "Название поля", "Feldname","Nom du champ","Nombre del campo","Nome del campo","Nazwa pola","Veldnaam","Nome do campo","Název pole","Názov poľa","Mező neve","Numele câmpului","Име на полето","Naziv polja","Ime polja","Όνομα πεδίου","Назва поля"]
        case .fieldValue: values = ["Arvo", "Value", "Värde", "Verdi", "Værdi", "Väärtus", "Vērtība", "Reikšmė", "Значение", "Wert","Valeur","Valor","Valore","Wartość","Waarde","Valor","Hodnota","Hodnota","Érték","Valoare","Стойност","Vrijednost","Vrednost","Τιμή","Значення"]
        case .addField: values = ["Lisää kenttä", "Add field", "Lägg till fält", "Legg til felt", "Tilføj felt", "Lisa väli", "Pievienot lauku", "Pridėti lauką", "Добавить поле", "Feld hinzufügen","Ajouter un champ","Añadir campo","Aggiungi campo","Dodaj pole","Veld toevoegen","Adicionar campo","Přidat pole","Pridať pole","Mező hozzáadása","Adaugă câmp","Добави поле","Dodaj polje","Dodaj polje","Προσθήκη πεδίου","Додати поле"]
        case .remove: values = ["Poista", "Delete", "Ta bort", "Slett", "Slet", "Kustuta", "Dzēst", "Pašalinti", "Удалить", "Löschen","Supprimer","Eliminar","Elimina","Usuń","Verwijderen","Eliminar","Odstranit","Odstrániť","Törlés","Șterge","Изтрий","Izbriši","Izbriši","Διαγραφή","Видалити"]
        case .fieldHeading: values = ["PDF-otsikko", "PDF section title", "PDF-avsnittets titel", "PDF-seksjonstittel", "PDF-afsnitstitel", "PDF-jaotise pealkiri", "PDF sadaļas nosaukums", "PDF skyriaus pavadinimas", "Заголовок раздела PDF", "PDF-Abschnittsüberschrift","Titre de section PDF","Título de sección PDF","Titolo della sezione PDF","Tytuł sekcji PDF","Titel van PDF-sectie","Título da secção PDF","Název sekce PDF","Názov sekcie PDF","PDF-szakasz címe","Titlul secțiunii PDF","Заглавие на раздела PDF","Naslov odjeljka PDF-a","Naslov razdelka PDF","Τίτλος ενότητας PDF","Заголовок розділу PDF"]
        }
        return values[index]
    }
}
