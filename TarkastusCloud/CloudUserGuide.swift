import SwiftUI

// Offline iOS-specific quick start; do not reuse Android-only workflows.
struct CloudUserGuide: View {
    let language: String
    @State private var selected = ""
    static let titles: [String:String] = ["en": "User guide",
"fi": "Käyttöohje",
"ru": "Руководство пользователя",
"sv": "Användarhandbok",
"nb": "Brukerveiledning",
"da": "Brugervejledning",
"et": "Kasutusjuhend",
"lv": "Lietotāja rokasgrāmata",
"lt": "Naudotojo vadovas",
"de": "Benutzerhandbuch",
"fr": "Guide utilisateur",
"es": "Guía de usuario",
"it": "Guida utente",
"pl": "Instrukcja obsługi",
"nl": "Gebruikershandleiding",
"pt": "Manual do utilizador",
"cs": "Uživatelská příručka",
"sk": "Používateľská príručka",
"hu": "Felhasználói útmutató",
"ro": "Ghid de utilizare",
"bg": "Ръководство за потребителя",
"hr": "Korisnički priručnik",
"sl": "Uporabniški priročnik",
"el": "Οδηγός χρήστη",
"uk": "Посібник користувача",
"is": "Notendahandbók"]
    static func title(_ language:String)->String {titles[language] ?? titles["en"]!}
    private static let instructions: [String:[String]] = ["en": ["Choose your interface language and configure the inspector profile, logo, signature and PDF layout in Settings.","Choose a report type, create or select the client and site, and fill in the observations. Save a draft before leaving the editor.","Add photographs from the camera or gallery, annotate them, and attach plans with numbered pins. Keep original evidence.","Choose the PDF language and paper size, preview the document and save it. Open the PDF archive to view or share saved files. Select reports from the same site to create a combined PDF with a cover and contents.","Create reusable templates for recurring inspections. Use search to find saved reports and templates.","Free needs internet for editing and creating reports; Premium adds offline work, no ads, private backups and shared finished PDFs. Subscription and Drive production access are not yet enabled in these test builds.","No app account registration is required. Google Drive is for shared finished PDFs, not for editing a shared database.","Keep private JSON backups outside shared folders. iOS backups are not Android database imports. Check the app’s privacy and subscription settings."],
"fi": ["Valitse käyttöliittymän kieli ja määritä asetuksissa tarkastajan tiedot, logo, allekirjoitus ja PDF-asettelu.","Valitse raporttityyppi, luo tai valitse asiakas ja kohde sekä kirjaa havainnot. Tallenna luonnos ennen editorista poistumista.","Lisää kuvia kamerasta tai galleriasta, tee merkinnät ja liitä piirustukset numeroituine pisteineen. Säilytä alkuperäinen aineisto.","Valitse PDF:n kieli ja paperikoko, esikatsele ja tallenna asiakirja. Avaa PDF-arkisto katselua ja jakamista varten. Valitse saman kohteen raportit yhdistelmäraporttiin, jossa on kansi ja sisällysluettelo.","Luo toistuvien tarkastusten mallipohjia. Etsi tallennettuja raportteja ja mallipohjia haulla.","Free vaatii internetyhteyden muokkaukseen ja raporttien luontiin; Premium mahdollistaa offline-työn, mainoksettomuuden, yksityiset varmuuskopiot ja valmiiden PDF-tiedostojen jakamisen. Tilauksen ja Driven tuotantokäyttö ei ole vielä käytössä näissä testiversioissa.","Sovellukseen ei rekisteröidä tiliä. Google Drive on valmiiden PDF-tiedostojen jakamiseen, ei yhteisen tietokannan muokkaamiseen.","Säilytä yksityiset JSON-varmuuskopiot erillään jaetuista kansioista. iOS-varmuuskopiot eivät ole Android-tietokantatuonteja. Tarkista tietosuoja- ja tilausasetukset."],
"ru": ["Выберите язык интерфейса и настройте данные инспектора, логотип, подпись и оформление PDF в настройках.","Выберите тип отчёта, создайте или выберите заказчика и объект, заполните наблюдения. Сохраните черновик перед выходом из редактора.","Добавляйте фотографии с камеры или из галереи, наносите отметки, прикрепляйте чертежи с номерными точками. Сохраняйте исходные материалы.","Выберите язык PDF и формат листа, просмотрите и сохраните документ. Открывайте архив PDF для просмотра и отправки. Для сводного PDF с титульным листом и оглавлением выберите отчёты одного объекта.","Создавайте шаблоны для повторяющихся проверок. Используйте поиск сохранённых отчётов и шаблонов.","Free требует интернет для создания и редактирования отчётов; Premium добавляет работу офлайн, отсутствие рекламы, личные копии и обмен готовыми PDF. Рабочие подписки и доступ к Drive ещё не включены в тестовых сборках.","Регистрация аккаунта в приложении не нужна. Google Drive предназначен для обмена готовыми PDF, а не для редактирования общей базы данных.","Храните личные резервные копии JSON отдельно от общих папок. Копии iOS не импортируют базу Android. Проверяйте настройки конфиденциальности и подписки."]]
    private static let names: [String:String] = ["en": "English",
"fi": "Suomi",
"ru": "Русский"]
    private var code:String {Self.instructions[selected] != nil ? selected : Self.instructions[language] != nil ? language : "en"}
    var body:some View {
        List {
            Section {
                Picker("Language",selection:Binding(get:{code},set:{selected=$0})) {
                    ForEach(Self.names.keys.sorted(),id:\.self) {Text(Self.names[$0] ?? $0).tag($0)}
                }
                if Self.instructions[language] == nil {Text("This iOS guide is currently available in "+Self.names.keys.sorted().compactMap{Self.names[$0]}.joined(separator:", ")+".").font(.caption).foregroundStyle(.secondary)}
            }
            Section("Tarkastus Cloud · iOS") {
                ForEach(Array((Self.instructions[code] ?? []).enumerated()),id:\.offset) { index, paragraph in
                    HStack(alignment:.top,spacing:10) {
                        Text(String(index+1)+".").font(.headline).foregroundStyle(.secondary)
                        Text(paragraph).fixedSize(horizontal:false,vertical:true)
                    }.padding(.vertical,4)
                }
            }
        }.navigationTitle(Self.title(language))
    }
}
