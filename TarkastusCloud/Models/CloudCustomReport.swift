import Foundation

// Optional storage on GeneralInspectionReport keeps old local archives decodable.
enum CloudFieldKind: String, Codable, CaseIterable, Identifiable {
    case heading = "HEADING", shortText = "SHORT_TEXT", longText = "LONG_TEXT", number = "NUMBER"
    case checkbox = "CHECKBOX", single = "SINGLE", multiple = "MULTIPLE", dateTime = "DATE_TIME"
    case table = "TABLE", photos = "PHOTOS", signature = "SIGNATURE"
    var id: String { rawValue }
    func title(_ language: String) -> String {
        switch self {
        case .heading: return CloudCustomWords.pick(language, ["Heading","Otsikko","Rubrik","Overskrift","Overskrift","Pealkiri","Virsraksts","Antraštė","Заголовок","Überschrift","Titre","Encabezado","Titolo","Nagłówek","Kop","Título","Nadpis","Nadpis","Címsor"])
        case .shortText: return CloudCustomWords.pick(language, ["Short text","Lyhyt teksti","Kort text","Kort tekst","Kort tekst","Lühike tekst","Īss teksts","Trumpas tekstas","Короткий текст","Kurztext","Texte court","Texto corto","Testo breve","Krótki tekst","Korte tekst","Texto curto","Krátký text","Krátky text","Rövid szöveg"])
        case .longText: return CloudCustomWords.pick(language, ["Long text","Pitkä teksti","Lång text","Lang tekst","Lang tekst","Pikk tekst","Garš teksts","Ilgas tekstas","Длинный текст","Langtext","Texte long","Texto largo","Testo lungo","Długi tekst","Lange tekst","Texto longo","Dlouhý text","Dlhý text","Hosszú szöveg"])
        case .number: return CloudCustomWords.pick(language, ["Number","Luku","Tal","Tall","Tal","Arv","Skaitlis","Skaičius","Число","Zahl","Nombre","Número","Numero","Liczba","Getal","Número","Číslo","Číslo","Szám"])
        case .checkbox: return CloudCustomWords.pick(language, ["Checkbox","Valintaruutu","Kryssruta","Avkrysningsboks","Afkrydsningsfelt","Märkeruut","Izvēles rūtiņa","Žymimasis langelis","Флажок","Kontrollkästchen","Case à cocher","Casilla","Casella di controllo","Pole wyboru","Selectievakje","Caixa de seleção","Zaškrtávací políčko","Začiarkavacie políčko","Jelölőnégyzet"])
        case .single: return CloudCustomWords.pick(language, ["Single choice","Yksi valinta","Ett val","Ett valg","Ét valg","Üks valik","Viena izvēle","Vienas pasirinkimas","Один вариант","Einfachauswahl","Choix unique","Opción única","Scelta singola","Wybór pojedynczy","Enkele keuze","Escolha única","Jedna možnost","Jedna možnosť","Egy választás"])
        case .multiple: return CloudCustomWords.pick(language, ["Multiple choices","Monta valintaa","Flera val","Flere valg","Flere valg","Mitu valikut","Vairākas izvēles","Keli pasirinkimai","Несколько вариантов","Mehrfachauswahl","Choix multiples","Opciones múltiples","Scelta multipla","Wybór wielokrotny","Meerdere keuzes","Escolha múltipla","Více možností","Viac možností","Több választás"])
        case .dateTime: return CloudCustomWords.pick(language, ["Date and time","Päivä ja aika","Datum och tid","Dato og tid","Dato og tid","Kuupäev ja kellaaeg","Datums un laiks","Data ir laikas","Дата и время","Datum und Uhrzeit","Date et heure","Fecha y hora","Data e ora","Data i godzina","Datum en tijd","Data e hora","Datum a čas","Dátum a čas","Dátum és idő"])
        case .table: return CloudCustomWords.pick(language, ["Table","Taulukko","Tabell","Tabell","Tabel","Tabel","Tabula","Lentelė","Таблица","Tabelle","Tableau","Tabla","Tabella","Tabela","Tabel","Tabela","Tabulka","Tabuľka","Táblázat"])
        case .photos: return CloudCustomWords.pick(language, ["Photos","Valokuvat","Foton","Bilder","Fotos","Fotod","Fotoattēli","Nuotraukos","Фотографии","Fotos","Photos","Fotos","Foto","Zdjęcia","Foto's","Fotografias","Fotografie","Fotografie","Fényképek"])
        case .signature: return CloudCustomWords.pick(language, ["Signature","Allekirjoitus","Underskrift","Signatur","Underskrift","Allkiri","Paraksts","Parašas","Подпись","Unterschrift","Signature","Firma","Firma","Podpis","Handtekening","Assinatura","Podpis","Podpis","Aláírás"])
        }
    }
}

enum CloudCustomWords {
    static func pick(_ language: String, _ words: [String]) -> String {
        let codes = ["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu"]
        return words[codes.firstIndex(of: String(language.split(separator: "-").first ?? "en")) ?? 0]
    }
    static func section(_ l: String) -> String { pick(l, ["Section","Osio","Avsnitt","Seksjon","Afsnit","Jaotis","Sadaļa","Skyrius","Раздел","Abschnitt","Section","Sección","Sezione","Sekcja","Sectie","Secção","Sekce","Sekcia","Szakasz"]) }
    static func addSection(_ l: String) -> String { pick(l, ["Add section","Lisää osio","Lägg till avsnitt","Legg til seksjon","Tilføj afsnit","Lisa jaotis","Pievienot sadaļu","Pridėti skyrių","Добавить раздел","Abschnitt hinzufügen","Ajouter une section","Añadir sección","Aggiungi sezione","Dodaj sekcję","Sectie toevoegen","Adicionar secção","Přidat sekci","Pridať sekciu","Szakasz hozzáadása"]) }
    static func design(_ l: String) -> String { pick(l, ["Edit structure","Muokkaa rakennetta","Redigera struktur","Rediger struktur","Rediger struktur","Muuda struktuuri","Rediģēt struktūru","Keisti struktūrą","Редактировать структуру","Struktur bearbeiten","Modifier la structure","Editar estructura","Modifica struttura","Edytuj strukturę","Structuur bewerken","Editar estrutura","Upravit strukturu","Upraviť štruktúru","Szerkezet szerkesztése"]) }
    static func required(_ l: String) -> String { pick(l, ["Required","Pakollinen","Obligatoriskt","Obligatorisk","Påkrævet","Kohustuslik","Obligāts","Privalomas","Обязательное поле","Pflichtfeld","Obligatoire","Obligatorio","Obbligatorio","Wymagane","Verplicht","Obrigatório","Povinné","Povinné","Kötelező"]) }
    static func missing(_ l: String) -> String { pick(l, ["Fill all required fields before creating the PDF.","Täytä pakolliset kentät ennen PDF:n luontia.","Fyll i obligatoriska fält innan PDF skapas.","Fyll ut obligatoriske felt før PDF opprettes.","Udfyld obligatoriske felter før PDF oprettes.","Täida kohustuslikud väljad enne PDF-i loomist.","Aizpildiet obligātos laukus pirms PDF izveides.","Užpildykite privalomus laukus prieš kurdami PDF.","Заполните обязательные поля перед созданием PDF.","Füllen Sie vor dem Erstellen der PDF-Datei alle Pflichtfelder aus.","Remplissez tous les champs obligatoires avant de créer le PDF.","Completa todos los campos obligatorios antes de crear el PDF.","Compila tutti i campi obbligatori prima di creare il PDF.","Wypełnij wszystkie wymagane pola przed utworzeniem PDF.","Vul alle verplichte velden in voordat u de PDF maakt.","Preencha todos os campos obrigatórios antes de criar o PDF.","Před vytvořením PDF vyplňte všechna povinná pole.","Pred vytvorením PDF vyplňte všetky povinné polia.","A PDF létrehozása előtt töltse ki az összes kötelező mezőt."]) }
    static func options(_ l: String) -> String { pick(l, ["Options or columns (one per line)","Vaihtoehdot tai sarakkeet (yksi rivillä)","Alternativ eller kolumner (en per rad)","Alternativer eller kolonner (én per linje)","Valg eller kolonner (ét pr. linje)","Valikud või veerud (üks real)","Varianti vai kolonnas (pa vienai rindā)","Variantai arba stulpeliai (po vieną eilutėje)","Варианты или столбцы (по одному на строку)","Optionen oder Spalten (eine pro Zeile)","Options ou colonnes (une par ligne)","Opciones o columnas (una por línea)","Opzioni o colonne (una per riga)","Opcje lub kolumny (po jednej w wierszu)","Opties of kolommen (één per regel)","Opções ou colunas (uma por linha)","Možnosti nebo sloupce (jeden na řádek)","Možnosti alebo stĺpce (jeden na riadok)","Lehetőségek vagy oszlopok (soronként egy)"]) }
    static func addRow(_ l: String) -> String { pick(l, ["Add row","Lisää rivi","Lägg till rad","Legg til rad","Tilføj række","Lisa rida","Pievienot rindu","Pridėti eilutę","Добавить строку","Zeile hinzufügen","Ajouter une ligne","Añadir fila","Aggiungi riga","Dodaj wiersz","Rij toevoegen","Adicionar linha","Přidat řádek","Pridať riadok","Sor hozzáadása"]) }
    static func yes(_ l: String) -> String { pick(l, ["Yes","Kyllä","Ja","Ja","Ja","Jah","Jā","Taip","Да","Ja","Oui","Sí","Sì","Tak","Ja","Sim","Ano","Áno","Igen"]) }
    static func no(_ l: String) -> String { pick(l, ["No","Ei","Nej","Nei","Nej","Ei","Nē","Ne","Нет","Nein","Non","No","No","Nie","Nee","Não","Ne","Nie","Nem"]) }
}

struct CloudCustomField: Codable, Equatable, Identifiable {
    var id = UUID().uuidString.lowercased()
    var label = ""
    var kind: CloudFieldKind = .shortText
    var required = false
    var optionText = ""
    var value = ""
    var attachments: [String] = []
    var rows: [[String]] = []
    // Optional for decoding earlier iOS records. Android exports these values.
    var photoColumns: Int? = nil
    var photoRows: Int? = nil
    var separatePhotoPages: Bool? = nil
    var gridColumns: Int { min(4, max(1, photoColumns ?? 2)) }
    var gridRows: Int { min(6, max(1, photoRows ?? 2)) }
    var options: [String] {
        var seen = Set<String>()
        return optionText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
    var columns: [String] { options.isEmpty ? ["1","2"] : Array(options.prefix(12)) }
    var isFilled: Bool {
        switch kind {
        case .heading: return true
        case .photos, .signature: return !attachments.isEmpty
        case .table: return rows.contains { $0.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }
        case .number:
            let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ",", with: ".")
            return Double(cleaned)?.isFinite == true
        case .checkbox: return value == "true" || value == "false"
        case .single: return options.contains(value)
        case .multiple: return value.components(separatedBy: .newlines).contains { options.contains($0) }
        case .dateTime: return ISO8601DateFormatter().date(from: value) != nil
        default: return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    mutating func clearValue() { value = ""; attachments = []; rows = [] }
}
struct CloudCustomSection: Codable, Equatable, Identifiable {
    var id = UUID().uuidString.lowercased()
    var title = ""
    var fields: [CloudCustomField] = []
}
