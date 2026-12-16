import Foundation
import CoreGraphics

enum CloudPDFPaper: String, Codable, CaseIterable, Identifiable {
    case a4 = "A4", a3 = "A3"
    var id: String { rawValue }
    var bounds: CGRect {
        switch self {
        case .a4: return CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
        case .a3: return CGRect(x: 0, y: 0, width: 841.89, height: 1190.55)
        }
    }
}
enum CloudPDFQuality: String, Codable, CaseIterable, Identifiable {
    case ordinary, high
    var id: String { rawValue }
    func title(_ l: String) -> String {
        switch self {
        case .ordinary: return CloudCustomWords.pick(l, ["Ordinary","Tavallinen","Normal","Vanlig","Normal","Tavaline","Parasta","Įprasta","Обычное","Standard","Standard","Normal","Standard","Standardowa","Standaard","Normal","Standardní","Štandardná","Normál","Standard","Стандартно","Standardna","Standardna","Κανονική","Звичайна"])
        case .high: return CloudCustomWords.pick(l, ["High","Korkea","Hög","Høy","Høj","Kõrge","Augsta","Aukšta","Высокое","Hoch","Élevée","Alta","Alta","Wysoka","Hoog","Alta","Vysoká","Vysoká","Magas","Ridicată","Високо","Visoka","Visoka","Υψηλή","Висока"])
        }
    }
}
struct CloudPDFOptions {
    static let photoCounts = [1, 2, 4, 6, 9, 12]
    static let paperKey = "cloudPDFPaper"
    static let countKey = "cloudPDFPhotoCount"
    static let qualityKey = "cloudPDFPhotoQuality"
    static var defaultPaper: CloudPDFPaper {
        CloudPDFPaper(rawValue: UserDefaults.standard.string(forKey: paperKey) ?? "") ?? .a4
    }
    static var defaultCount: Int {
        let n = UserDefaults.standard.integer(forKey: countKey)
        return photoCounts.contains(n) ? n : 4
    }
    static var quality: CloudPDFQuality {
        CloudPDFQuality(rawValue: UserDefaults.standard.string(forKey: qualityKey) ?? "") ?? .ordinary
    }
    static func grid(_ n: Int) -> (columns: Int, rows: Int) {
        switch n {
        case 1: return (1, 1)
        case 2: return (1, 2)
        case 6: return (2, 3)
        case 9: return (3, 3)
        case 12: return (3, 4)
        default: return (2, 2)
        }
    }
}
enum CloudPDFWords {
    static func saveLocally(_ l: String) -> String { CloudCustomWords.pick(l, ["Save PDF locally","Tallenna PDF laitteelle","Spara PDF lokalt","Lagre PDF lokalt","Gem PDF lokalt","Salvesta PDF seadmesse","Saglabāt PDF ierīcē","Įrašyti PDF į įrenginį","Сохранить PDF на устройстве","PDF lokal speichern","Enregistrer le PDF localement","Guardar PDF en el dispositivo","Salva PDF sul dispositivo","Zapisz PDF na urządzeniu","PDF lokaal opslaan","Guardar PDF no dispositivo","Uložit PDF do zařízení","Uložiť PDF do zariadenia","PDF mentése az eszközre","Salvează PDF pe dispozitiv","Запази PDF на устройството","Spremi PDF na uređaj","Shrani PDF v napravo","Αποθήκευση PDF στη συσκευή","Зберегти PDF на пристрої"]) }
    static func settings(_ l: String) -> String { CloudCustomWords.pick(l, ["PDF settings","PDF-asetukset","PDF-inställningar","PDF-innstillinger","PDF-indstillinger","PDF-i seaded","PDF iestatījumi","PDF nustatymai","Настройки PDF","PDF-Einstellungen","Paramètres PDF","Ajustes de PDF","Impostazioni PDF","Ustawienia PDF","PDF-instellingen","Definições de PDF","Nastavení PDF","Nastavenia PDF","PDF-beállítások","Setări PDF","Настройки на PDF","Postavke PDF-a","Nastavitve PDF","Ρυθμίσεις PDF","Налаштування PDF"]) }
    static func paper(_ l: String) -> String { CloudCustomWords.pick(l, ["Paper size","Paperikoko","Pappersstorlek","Papirstørrelse","Papirstørrelse","Paberi suurus","Papīra izmērs","Popieriaus dydis","Формат страницы","Papierformat","Format du papier","Tamaño del papel","Formato carta","Format papieru","Papierformaat","Formato do papel","Formát papíru","Formát papiera","Papírméret","Format hârtie","Размер на хартията","Veličina papira","Velikost papirja","Μέγεθος χαρτιού","Формат паперу"]) }
    static func count(_ l: String) -> String { CloudCustomWords.pick(l, ["Photos per page","Kuvia sivulla","Foton per sida","Bilder per side","Fotos pr. side","Fotosid lehel","Foto lapā","Nuotraukos puslapyje","Фотографий на странице","Fotos pro Seite","Photos par page","Fotos por página","Foto per pagina","Zdjęcia na stronie","Foto's per pagina","Fotografias por página","Fotografií na stránku","Fotografií na stranu","Fényképek oldalanként","Fotografii pe pagină","Снимки на страница","Fotografije po stranici","Fotografije na stran","Φωτογραφίες ανά σελίδα","Фотографій на сторінці"]) }
    static func quality(_ l: String) -> String { CloudCustomWords.pick(l, ["Photo quality","Kuvien laatu","Bildkvalitet","Bildekvalitet","Billedkvalitet","Fotode kvaliteet","Foto kvalitāte","Nuotraukų kokybė","Качество фотографий","Fotoqualität","Qualité des photos","Calidad de las fotos","Qualità foto","Jakość zdjęć","Fotokwaliteit","Qualidade das fotografias","Kvalita fotografií","Kvalita fotografií","Fényképminőség","Calitatea fotografiilor","Качество на снимките","Kvaliteta fotografija","Kakovost fotografij","Ποιότητα φωτογραφιών","Якість фотографій"]) }
    static func preview(_ l: String) -> String { CloudCustomWords.pick(l, ["Preview PDF","PDF-esikatselu","Förhandsvisa PDF","Forhåndsvis PDF","Vis PDF","PDF-i eelvaade","PDF priekšskatījums","PDF peržiūra","Предпросмотр PDF","PDF-Vorschau","Aperçu du PDF","Vista previa del PDF","Anteprima PDF","Podgląd PDF","PDF-voorbeeld","Pré-visualizar PDF","Náhled PDF","Náhľad PDF","PDF előnézete","Previzualizare PDF","Преглед на PDF","Pretpregled PDF-a","Predogled PDF","Προεπισκόπηση PDF","Попередній перегляд PDF"]) }
    static func columns(_ l: String) -> String { CloudCustomWords.pick(l, ["Columns","Sarakkeet","Kolumner","Kolonner","Kolonner","Veerud","Kolonnas","Stulpeliai","Столбцы","Spalten","Colonnes","Columnas","Colonne","Kolumny","Kolommen","Colunas","Sloupce","Stĺpce","Oszlopok","Coloane","Колони","Stupci","Stolpci","Στήλες","Стовпці"]) }
    static func rows(_ l: String) -> String { CloudCustomWords.pick(l, ["Rows","Rivit","Rader","Rader","Rækker","Read","Rindas","Eilutės","Ряды","Zeilen","Lignes","Filas","Righe","Wiersze","Rijen","Linhas","Řádky","Riadky","Sorok","Rânduri","Редове","Redci","Vrstice","Γραμμές","Рядки"]) }
    static func separate(_ l: String) -> String { CloudCustomWords.pick(l, ["Separate photo pages","Erilliset kuvasivut","Separata fotosidor","Separate bildesider","Separate fotosider","Eraldi fotolehed","Atsevišķas foto lapas","Atskiri nuotraukų puslapiai","Отдельные фотостраницы","Separate Fotoseiten","Pages de photos séparées","Páginas de fotos separadas","Pagine foto separate","Oddzielne strony zdjęć","Afzonderlijke fotopagina's","Páginas de fotografias separadas","Samostatné stránky fotografií","Samostatné strany fotografií","Külön fényképoldalak","Pagini separate cu fotografii","Отделни страници със снимки","Odvojene stranice s fotografijama","Ločene strani s fotografijami","Ξεχωριστές σελίδες φωτογραφιών","Окремі сторінки з фото"]) }
}

enum CloudPDFPages: String, Codable, CaseIterable {
    case all, first, last
    func visible(_ page:Int,_ total:Int)->Bool {
        self == .all || (self == .first && page == 1) || (self == .last && page == total)
    }
}
enum CloudPDFField: String, Codable, CaseIterable {
    case inspector, certificate, phone, email, header, footer, logo, signature
    var label: String {
        switch self {
        case .inspector: return "Tarkastaja"
        case .certificate: return "Sertifikaatti"
        case .phone: return "Puhelin"
        case .email: return "Sähköposti"
        case .header: return "Ylätunniste"
        case .footer: return "Alatunniste"
        case .logo: return "Logo"
        case .signature: return "Signature"
        }
    }
}
struct CloudPDFPlacement: Codable, Equatable {
    var enabled = true
    var right = false
    var bottom = false
    var pages: CloudPDFPages = .first
}
struct CloudPDFLayout: Codable, Equatable {
    var fields: [String:CloudPDFPlacement] = [:]
    var pageNumbers = true
    // An absent entry uses the original body/legacy footer layout.
    static func suggested(_ field:CloudPDFField)->CloudPDFPlacement {
        CloudPDFPlacement(right:field == .logo || field == .signature,
                          bottom:field == .footer || field == .signature,
                          pages:field == .footer || field == .signature ? .last : .first)
    }
    func placement(_ field:CloudPDFField)->CloudPDFPlacement? { fields[field.rawValue] }
    mutating func set(_ field:CloudPDFField,_ placement:CloudPDFPlacement?) { fields[field.rawValue]=placement }
}
