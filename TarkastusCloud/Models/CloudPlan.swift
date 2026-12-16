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
    var photoNumber: Int? = nil
    var label: String { String(number) + (photoNumber.map { "." + String($0) } ?? "") }
    var id: String { label }
}
enum CloudMediaWords {
    static func plans(_ l: String) -> String { CloudCustomWords.pick(l, ["Plans","Piirustukset","Ritningar","Tegninger","Tegninger","Joonised","Rasējumi","Brėžiniai","Чертежи","Pläne","Plans","Planos","Disegni","Rysunki","Tekeningen","Plantas","Výkresy","Výkresy","Tervrajzok","Planuri","Чертежи","Nacrti","Načrti","Σχέδια","Креслення"]) }
    static func importPlan(_ l: String) -> String { CloudCustomWords.pick(l, ["Import PDF plan","Tuo PDF-piirustus","Importera PDF-ritning","Importer PDF-tegning","Importér PDF-tegning","Impordi PDF-joonis","Importēt PDF rasējumu","Importuoti PDF brėžinį","Импорт чертежа PDF","PDF-Plan importieren","Importer un plan PDF","Importar plano PDF","Importa disegno PDF","Importuj rysunek PDF","PDF-tekening importeren","Importar planta PDF","Importovat výkres PDF","Importovať výkres PDF","PDF-tervrajz importálása","Importă plan PDF","Импортирай PDF чертеж","Uvezi PDF nacrt","Uvozi načrt PDF","Εισαγωγή σχεδίου PDF","Імпортувати креслення PDF"]) }
    static func page(_ l: String) -> String { CloudCustomWords.pick(l, ["Page","Sivu","Sida","Side","Side","Leht","Lapa","Puslapis","Страница","Seite","Page","Página","Pagina","Strona","Pagina","Página","Stránka","Strana","Oldal","Pagină","Страница","Stranica","Stran","Σελίδα","Сторінка"]) }
    static func addPages(_ l: String) -> String { CloudCustomWords.pick(l, ["Add selected pages","Lisää valitut sivut","Lägg till valda sidor","Legg til valgte sider","Tilføj valgte sider","Lisa valitud lehed","Pievienot izvēlētās lapas","Pridėti pasirinktus puslapius","Добавить выбранные страницы","Ausgewählte Seiten hinzufügen","Ajouter les pages sélectionnées","Añadir páginas seleccionadas","Aggiungi pagine selezionate","Dodaj wybrane strony","Geselecteerde pagina's toevoegen","Adicionar páginas selecionadas","Přidat vybrané stránky","Pridať vybrané strany","Kijelölt oldalak hozzáadása","Adaugă paginile selectate","Добави избраните страници","Dodaj odabrane stranice","Dodaj izbrane strani","Προσθήκη επιλεγμένων σελίδων","Додати вибрані сторінки"]) }
    static func pin(_ l: String) -> String { CloudCustomWords.pick(l, ["Mark on plan","Merkitse piirustukseen","Markera på ritning","Marker på tegning","Markér på tegning","Märgi joonisele","Atzīmēt rasējumā","Pažymėti brėžinyje","Отметить на чертеже","Im Plan markieren","Marquer sur le plan","Marcar en el plano","Segna sul disegno","Zaznacz na rysunku","Markeren op tekening","Marcar na planta","Označit ve výkresu","Označiť vo výkrese","Jelölés a tervrajzon","Marchează pe plan","Отбележи върху чертежа","Označi na nacrtu","Označi na načrtu","Σήμανση στο σχέδιο","Позначити на кресленні"]) }
    static func tap(_ l: String) -> String { CloudCustomWords.pick(l, ["Tap the position on the plan.","Napauta kohtaa piirustuksessa.","Tryck på platsen på ritningen.","Trykk på stedet på tegningen.","Tryk på stedet på tegningen.","Puuduta asukohta joonisel.","Pieskarieties vietai rasējumā.","Palieskite vietą brėžinyje.","Нажмите на нужное место чертежа.","Tippen Sie auf die Position im Plan.","Touchez la position sur le plan.","Pulsa la posición en el plano.","Tocca la posizione sul disegno.","Dotknij miejsca na rysunku.","Tik op de positie op de tekening.","Toque na posição na planta.","Klepněte na místo ve výkresu.","Ťuknite na miesto vo výkrese.","Koppintson a helyre a tervrajzon.","Atingeți poziția pe plan.","Докоснете мястото върху чертежа.","Dodirnite mjesto na nacrtu.","Tapnite mesto na načrtu.","Πατήστε τη θέση στο σχέδιο.","Торкніться місця на кресленні."]) }
    static func comment(_ l: String) -> String { CloudCustomWords.pick(l, ["Comment","Kommentti","Kommentar","Kommentar","Kommentar","Kommentaar","Komentārs","Komentaras","Комментарий","Kommentar","Commentaire","Comentario","Commento","Komentarz","Opmerking","Comentário","Komentář","Komentár","Megjegyzés","Comentariu","Коментар","Komentar","Komentar","Σχόλιο","Коментар"]) }
    static func edit(_ l: String) -> String { CloudCustomWords.pick(l, ["Edit image","Muokkaa kuvaa","Redigera bild","Rediger bilde","Rediger billede","Muuda pilti","Rediģēt attēlu","Redaguoti vaizdą","Редактировать изображение","Bild bearbeiten","Modifier l’image","Editar imagen","Modifica immagine","Edytuj obraz","Afbeelding bewerken","Editar imagem","Upravit obrázek","Upraviť obrázok","Kép szerkesztése","Editează imaginea","Редактирай изображението","Uredi sliku","Uredi sliko","Επεξεργασία εικόνας","Редагувати зображення"]) }
    static func original(_ l: String) -> String { CloudCustomWords.pick(l, ["Restore original","Palauta alkuperäinen","Återställ original","Gjenopprett original","Gendan original","Taasta originaal","Atjaunot oriģinālu","Atkurti originalą","Вернуть оригинал","Original wiederherstellen","Restaurer l’original","Restaurar original","Ripristina originale","Przywróć oryginał","Origineel herstellen","Restaurar original","Obnovit originál","Obnoviť originál","Eredeti visszaállítása","Restabilește originalul","Възстанови оригинала","Vrati izvornik","Obnovi izvirnik","Επαναφορά πρωτοτύπου","Відновити оригінал"]) }
    static func undo(_ l: String) -> String { CloudCustomWords.pick(l, ["Undo","Kumoa","Ångra","Angre","Fortryd","Võta tagasi","Atsaukt","Atšaukti","Отменить действие","Rückgängig","Annuler","Deshacer","Annulla","Cofnij","Ongedaan maken","Anular","Zpět","Späť","Visszavonás","Anulează","Отмени","Poništi","Razveljavi","Αναίρεση","Скасувати дію"]) }
    static func caption(_ l: String) -> String { CloudCustomWords.pick(l, ["Photo caption","Kuvateksti","Bildtext","Bildtekst","Billedtekst","Foto kirjeldus","Attēla paraksts","Nuotraukos aprašymas","Описание фотографии","Bildbeschreibung","Légende de la photo","Descripción de la foto","Didascalia foto","Opis zdjęcia","Fotobijschrift","Legenda da fotografia","Popis fotografie","Popis fotografie","Képaláírás","Legendă fotografie","Описание на снимката","Opis fotografije","Opis fotografije","Λεζάντα φωτογραφίας","Опис фотографії"]) }
    static func category(_ l: String) -> String { CloudCustomWords.pick(l, ["Photo category","Kuvan tyyppi","Fotokategori","Fotokategori","Fotokategori","Foto kategooria","Foto kategorija","Nuotraukos kategorija","Категория фотографии","Fotokategorie","Catégorie de photo","Categoría de foto","Categoria foto","Kategoria zdjęcia","Fotocategorie","Categoria da fotografia","Kategorie fotografie","Kategória fotografie","Fényképkategória","Categoria fotografiei","Категория на снимката","Kategorija fotografije","Kategorija fotografije","Κατηγορία φωτογραφίας","Категорія фотографії"]) }
    static func categoryTitle(_ category: String, _ l: String) -> String {
        switch category {
        case "before": return CloudCustomWords.pick(l, ["Before remediation","Ennen korjausta","Före åtgärd","Før utbedring","Før udbedring","Enne parandamist","Pirms novēršanas","Prieš šalinimą","До устранения","Vor der Mängelbeseitigung","Avant correction","Antes de la reparación","Prima della riparazione","Przed usunięciem usterki","Vóór herstel","Antes da reparação","Před odstraněním závady","Pred odstránením poruchy","Javítás előtt","Înainte de remediere","Преди отстраняване","Prije sanacije","Pred odpravo napake","Πριν την αποκατάσταση","До усунення"])
        case "after": return CloudCustomWords.pick(l, ["After remediation","Korjauksen jälkeen","Efter åtgärd","Etter utbedring","Efter udbedring","Pärast parandamist","Pēc novēršanas","Po šalinimo","После устранения","Nach der Mängelbeseitigung","Après correction","Después de la reparación","Dopo la riparazione","Po usunięciu usterki","Na herstel","Depois da reparação","Po odstranění závady","Po odstránení poruchy","Javítás után","După remediere","След отстраняване","Nakon sanacije","Po odpravi napake","Μετά την αποκατάσταση","Після усунення"])
        default: return CloudCustomWords.pick(l, ["Photos","Valokuvat","Fotografier","Bilder","Fotos","Fotod","Fotogrāfijas","Nuotraukos","Обычные фотографии","Fotos","Photos","Fotos","Foto","Zdjęcia","Foto's","Fotografias","Fotografie","Fotografie","Fényképek","Fotografii","Снимки","Fotografije","Fotografije","Φωτογραφίες","Фотографії"])
        }
    }
}
