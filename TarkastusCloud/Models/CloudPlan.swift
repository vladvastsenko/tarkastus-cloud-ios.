import Foundation

// Coordinates are normalized to the image, never the device screen.
struct CloudPlanPage: Codable, Equatable, Identifiable {
    var id = UUID().uuidString.lowercased()
    var title: String
    var page: Int
    var imagePath: String
    var annotatedPath: String? = nil
    var comment: String = ""
    var displayPath: String { annotatedPath ?? imagePath }
}
struct CloudPlanPin: Codable, Equatable {
    var pageID: String
    var x: Double
    var y: Double
    var valid: Bool { x.isFinite && y.isFinite && (0...1).contains(x) && (0...1).contains(y) }
}
struct CloudNumberedPin: Equatable, Identifiable {
    let number: Int
    let pin: CloudPlanPin
    var id: Int { number }
}
enum CloudMediaWords {
    static func plans(_ l: String) -> String { CloudCustomWords.pick(l, ["Plans","Piirustukset","Ritningar","Tegninger","Tegninger","Joonised","Rasējumi","Brėžiniai","Чертежи"]) }
    static func importPlan(_ l: String) -> String { CloudCustomWords.pick(l, ["Import PDF plan","Tuo PDF-piirustus","Importera PDF-ritning","Importer PDF-tegning","Importér PDF-tegning","Impordi PDF-joonis","Importēt PDF rasējumu","Importuoti PDF brėžinį","Импорт чертежа PDF"]) }
    static func page(_ l: String) -> String { CloudCustomWords.pick(l, ["Page","Sivu","Sida","Side","Side","Leht","Lapa","Puslapis","Страница"]) }
    static func addPages(_ l: String) -> String { CloudCustomWords.pick(l, ["Add selected pages","Lisää valitut sivut","Lägg till valda sidor","Legg til valgte sider","Tilføj valgte sider","Lisa valitud lehed","Pievienot izvēlētās lapas","Pridėti pasirinktus puslapius","Добавить выбранные страницы"]) }
    static func pin(_ l: String) -> String { CloudCustomWords.pick(l, ["Mark on plan","Merkitse piirustukseen","Markera på ritning","Marker på tegning","Markér på tegning","Märgi joonisele","Atzīmēt rasējumā","Pažymėti brėžinyje","Отметить на чертеже"]) }
    static func tap(_ l: String) -> String { CloudCustomWords.pick(l, ["Tap the position on the plan.","Napauta kohtaa piirustuksessa.","Tryck på platsen på ritningen.","Trykk på stedet på tegningen.","Tryk på stedet på tegningen.","Puuduta asukohta joonisel.","Pieskarieties vietai rasējumā.","Palieskite vietą brėžinyje.","Нажмите на нужное место чертежа."]) }
    static func comment(_ l: String) -> String { CloudCustomWords.pick(l, ["Comment","Kommentti","Kommentar","Kommentar","Kommentar","Kommentaar","Komentārs","Komentaras","Комментарий"]) }
    static func edit(_ l: String) -> String { CloudCustomWords.pick(l, ["Edit image","Muokkaa kuvaa","Redigera bild","Rediger bilde","Rediger billede","Muuda pilti","Rediģēt attēlu","Redaguoti vaizdą","Редактировать изображение"]) }
    static func original(_ l: String) -> String { CloudCustomWords.pick(l, ["Restore original","Palauta alkuperäinen","Återställ original","Gjenopprett original","Gendan original","Taasta originaal","Atjaunot oriģinālu","Atkurti originalą","Вернуть оригинал"]) }
    static func undo(_ l: String) -> String { CloudCustomWords.pick(l, ["Undo","Kumoa","Ångra","Angre","Fortryd","Võta tagasi","Atsaukt","Atšaukti","Отменить действие"]) }
    static func caption(_ l: String) -> String { CloudCustomWords.pick(l, ["Photo caption","Kuvateksti","Bildtext","Bildtekst","Billedtekst","Foto kirjeldus","Attēla paraksts","Nuotraukos aprašymas","Описание фотографии"]) }
    static func category(_ l: String) -> String { CloudCustomWords.pick(l, ["Photo category","Kuvan tyyppi","Fotokategori","Fotokategori","Fotokategori","Foto kategooria","Foto kategorija","Nuotraukos kategorija","Категория фотографии"]) }
    static func categoryTitle(_ category: String, _ l: String) -> String {
        switch category {
        case "before": return CloudCustomWords.pick(l, ["Before remediation","Ennen korjausta","Före åtgärd","Før utbedring","Før udbedring","Enne parandamist","Pirms novēršanas","Prieš šalinimą","До устранения"])
        case "after": return CloudCustomWords.pick(l, ["After remediation","Korjauksen jälkeen","Efter åtgärd","Etter utbedring","Efter udbedring","Pärast parandamist","Pēc novēršanas","Po šalinimo","После устранения"])
        default: return CloudCustomWords.pick(l, ["Photos","Valokuvat","Fotografier","Bilder","Fotos","Fotod","Fotogrāfijas","Nuotraukos","Обычные фотографии"])
        }
    }
}
