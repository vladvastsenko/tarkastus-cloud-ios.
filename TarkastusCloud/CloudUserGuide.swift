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
"ru": ["Выберите язык интерфейса и настройте данные инспектора, логотип, подпись и оформление PDF в настройках.","Выберите тип отчёта, создайте или выберите заказчика и объект, заполните наблюдения. Сохраните черновик перед выходом из редактора.","Добавляйте фотографии с камеры или из галереи, наносите отметки, прикрепляйте чертежи с номерными точками. Сохраняйте исходные материалы.","Выберите язык PDF и формат листа, просмотрите и сохраните документ. Открывайте архив PDF для просмотра и отправки. Для сводного PDF с титульным листом и оглавлением выберите отчёты одного объекта.","Создавайте шаблоны для повторяющихся проверок. Используйте поиск сохранённых отчётов и шаблонов.","Free требует интернет для создания и редактирования отчётов; Premium добавляет работу офлайн, отсутствие рекламы, личные копии и обмен готовыми PDF. Рабочие подписки и доступ к Drive ещё не включены в тестовых сборках.","Регистрация аккаунта в приложении не нужна. Google Drive предназначен для обмена готовыми PDF, а не для редактирования общей базы данных.","Храните личные резервные копии JSON отдельно от общих папок. Копии iOS не импортируют базу Android. Проверяйте настройки конфиденциальности и подписки."],
"sv": ["Välj språk, kund, objekt och rapporttyp. Fyll i observationer och spara utkast. Lägg till foton, markeringar och ritningar med numrerade punkter. Välj PDF-språk och pappersstorlek, förhandsgranska och spara. Sök rapporter och mallar; kombinera rapporter från samma objekt med omslag och innehållsförteckning.","Ställ in personuppgifter, logotyp, signatur och PDF-layout. Free kräver internet för redigering; Premium ger offlinearbete, inga annonser, privata säkerhetskopior och delning av färdiga PDF-filer. Produktionstjänster för abonnemang och Drive är ännu inte aktiverade i testversionerna.","Ingen registrering av appkonto. Drive delar färdiga PDF-filer, inte en gemensam databas. Förvara privata JSON-kopior separat; de kan inte importera Android-databaser."],
"nb": ["Velg språk, kunde, prosjekt og rapporttype. Registrer observasjoner og lagre utkast. Legg til bilder, merknader og tegninger med nummererte punkter. Velg PDF-språk og papirformat, forhåndsvis og lagre. Søk i rapporter og maler; slå sammen rapporter fra samme prosjekt med forside og innholdsfortegnelse.","Angi personopplysninger, logo, signatur og PDF-oppsett. Free krever nett for redigering; Premium gir frakoblet arbeid, ingen annonser, private sikkerhetskopier og deling av ferdige PDF-er. Produksjonstilgang til abonnement og Drive er ikke aktivert i testversjonene.","Ingen appkontoregistrering. Drive deler ferdige PDF-er, ikke en felles database. Oppbevar private JSON-kopier separat; de importerer ikke Android-databaser."],
"da": ["Vælg sprog, kunde, projekt og rapporttype. Registrer observationer og gem kladden. Tilføj fotos, markeringer og tegninger med nummererede punkter. Vælg PDF-sprog og papirformat, se forhåndsvisning og gem. Søg i rapporter og skabeloner; saml rapporter fra samme projekt med forside og indholdsfortegnelse.","Indstil personoplysninger, logo, underskrift og PDF-layout. Free kræver internet til redigering; Premium giver offlinearbejde, ingen reklamer, private sikkerhedskopier og deling af færdige PDF'er. Abonnement og Drive er endnu ikke aktiveret til produktionsbrug i testversionerne.","Ingen registrering af appkonto. Drive deler færdige PDF'er, ikke en fælles database. Opbevar private JSON-kopier separat; de importerer ikke Android-databaser."],
"et": ["Vali keel, klient, objekt ja aruande liik. Lisa tähelepanekud ning salvesta mustand. Lisa fotod, märgised ja nummerdatud punktidega joonised. Vali PDF-i keel ja paberiformaat, vaata eelvaadet ning salvesta. Otsi aruandeid ja malle; ühenda sama objekti aruanded kaanelehe ja sisukorraga.","Seadista isikuandmed, logo, allkiri ja PDF-i paigutus. Free nõuab muutmiseks internetti; Premium võimaldab võrguühenduseta tööd, reklaamivabadust, privaatseid varukoopiaid ja valmis PDF-ide jagamist. Tellimused ja Drive pole testversioonides veel tootmiskasutuseks lubatud.","Rakenduse konto registreerimist ei nõuta. Drive jagab valmis PDF-e, mitte ühist andmebaasi. Hoia privaatseid JSON-varukoopiaid eraldi; need ei impordi Androidi andmebaase."],
"lv": ["Izvēlieties valodu, klientu, objektu un pārskata veidu. Ierakstiet novērojumus un saglabājiet melnrakstu. Pievienojiet fotoattēlus, atzīmes un rasējumus ar numurētiem punktiem. Izvēlieties PDF valodu un papīra formātu, priekšskatiet un saglabājiet. Meklējiet pārskatus un veidnes; apvienojiet viena objekta pārskatus ar titullapu un satura rādītāju.","Iestatiet personas datus, logotipu, parakstu un PDF izkārtojumu. Free rediģēšanai nepieciešams internets; Premium nodrošina darbu bezsaistē, bez reklāmām, privātas rezerves kopijas un gatavu PDF kopīgošanu. Abonementi un Drive testa versijās vēl nav aktivizēti ražošanas lietošanai.","Lietotnes konts nav jāreģistrē. Drive kopīgo gatavus PDF, nevis kopīgu datubāzi. Glabājiet privātās JSON kopijas atsevišķi; tās neimportē Android datubāzes."],
"lt": ["Pasirinkite kalbą, klientą, objektą ir ataskaitos tipą. Įrašykite pastabas ir išsaugokite juodraštį. Pridėkite nuotraukų, žymų ir brėžinių su numeruotais taškais. Pasirinkite PDF kalbą ir lapo formatą, peržiūrėkite ir išsaugokite. Ieškokite ataskaitų bei šablonų; sujunkite to paties objekto ataskaitas su tituliniu lapu ir turiniu.","Nustatykite asmens duomenis, logotipą, parašą ir PDF išdėstymą. Free redagavimui reikia interneto; Premium leidžia dirbti neprisijungus, be reklamų, kurti privačias kopijas ir dalytis baigtais PDF. Prenumeratos ir Drive dar neįjungti gamybiniam naudojimui bandomosiose versijose.","Programėlės paskyros registruoti nereikia. Drive dalijamasi baigtais PDF, o ne bendra duomenų baze. Privačias JSON kopijas laikykite atskirai; jos neimportuoja Android duomenų bazių."],
"de": ["Sprache, Auftraggeber, Objekt und Berichtsart auswählen. Beobachtungen erfassen und Entwurf speichern. Fotos, Markierungen und Pläne mit nummerierten Punkten hinzufügen. PDF-Sprache und Papierformat wählen, Vorschau prüfen und speichern. Berichte und Vorlagen suchen; Berichte desselben Objekts mit Deckblatt und Inhaltsverzeichnis zusammenführen.","Persönliche Daten, Logo, Unterschrift und PDF-Layout einstellen. Free benötigt Internet zur Bearbeitung; Premium bietet Offline-Arbeit, Werbefreiheit, private Sicherungen und Austausch fertiger PDFs. Abonnements und Drive sind in Testversionen noch nicht für den Produktivbetrieb aktiviert.","Keine Registrierung eines App-Kontos. Drive dient dem Austausch fertiger PDFs, nicht einer gemeinsamen Datenbank. Private JSON-Sicherungen getrennt aufbewahren; sie importieren keine Android-Datenbanken."],
"fr": ["Choisissez la langue, le client, le chantier et le type de rapport. Saisissez les observations et enregistrez le brouillon. Ajoutez photos, annotations et plans numérotés. Choisissez la langue et le format du PDF, vérifiez l’aperçu puis enregistrez. Recherchez rapports et modèles; regroupez les rapports du même chantier avec couverture et sommaire.","Configurez données personnelles, logo, signature et mise en page PDF. Free exige Internet pour modifier; Premium permet le travail hors ligne, sans publicité, les sauvegardes privées et le partage des PDF terminés. Les abonnements et Drive ne sont pas encore activés en production dans les versions de test.","Aucun compte applicatif à créer. Drive partage les PDF terminés, pas une base commune. Conservez les sauvegardes JSON privées séparément; elles n’importent pas les bases Android."],
"es": ["Elija idioma, cliente, obra y tipo de informe. Registre observaciones y guarde el borrador. Añada fotos, anotaciones y planos con puntos numerados. Elija idioma y tamaño del PDF, revise la vista previa y guarde. Busque informes y plantillas; combine informes de la misma obra con portada e índice.","Configure datos personales, logotipo, firma y diseño PDF. Free requiere Internet para editar; Premium ofrece trabajo sin conexión, sin anuncios, copias privadas y uso compartido de PDF terminados. Las suscripciones y Drive aún no están habilitados para producción en las versiones de prueba.","No se requiere registrar una cuenta de la aplicación. Drive comparte PDF terminados, no una base de datos común. Guarde las copias JSON privadas por separado; no importan bases de datos Android."],
"it": ["Scegli lingua, cliente, cantiere e tipo di rapporto. Registra le osservazioni e salva la bozza. Aggiungi foto, annotazioni e disegni con punti numerati. Scegli lingua e formato PDF, controlla l’anteprima e salva. Cerca rapporti e modelli; unisci rapporti dello stesso cantiere con copertina e indice.","Imposta dati personali, logo, firma e impaginazione PDF. Free richiede Internet per modificare; Premium offre lavoro offline, niente pubblicità, backup privati e condivisione dei PDF completati. Abbonamenti e Drive non sono ancora attivi in produzione nelle versioni di prova.","Non è richiesta la registrazione di un account dell’app. Drive condivide PDF completati, non un database comune. Conserva separatamente i backup JSON privati; non importano database Android."],
"pl": ["Wybierz język, klienta, obiekt i typ raportu. Zapisz obserwacje i wersję roboczą. Dodaj zdjęcia, oznaczenia i plany z ponumerowanymi punktami. Wybierz język i format PDF, sprawdź podgląd i zapisz. Wyszukuj raporty i szablony; połącz raporty tego samego obiektu ze stroną tytułową i spisem treści.","Ustaw dane osobowe, logo, podpis i układ PDF. Free wymaga internetu do edycji; Premium umożliwia pracę offline, brak reklam, prywatne kopie i udostępnianie gotowych PDF. Subskrypcje i Drive nie są jeszcze aktywne produkcyjnie w wersjach testowych.","Nie trzeba rejestrować konta aplikacji. Drive udostępnia gotowe PDF, nie wspólną bazę danych. Przechowuj prywatne kopie JSON oddzielnie; nie importują baz Android."],
"nl": ["Kies taal, klant, project en rapporttype. Registreer bevindingen en sla het concept op. Voeg foto's, markeringen en tekeningen met genummerde punten toe. Kies PDF-taal en papierformaat, controleer het voorbeeld en sla op. Zoek rapporten en sjablonen; combineer rapporten van hetzelfde project met voorblad en inhoudsopgave.","Stel persoonsgegevens, logo, handtekening en PDF-opmaak in. Free vereist internet voor bewerken; Premium biedt offline werken, geen advertenties, privéback-ups en delen van voltooide PDF's. Abonnementen en Drive zijn nog niet voor productie geactiveerd in testversies.","Geen registratie van een app-account. Drive deelt voltooide PDF's, geen gedeelde database. Bewaar privé-JSON-back-ups apart; ze importeren geen Android-databases."],
"pt": ["Escolha idioma, cliente, obra e tipo de relatório. Registe observações e guarde o rascunho. Adicione fotografias, anotações e plantas com pontos numerados. Escolha idioma e formato do PDF, confira a pré-visualização e guarde. Pesquise relatórios e modelos; combine relatórios da mesma obra com capa e índice.","Configure dados pessoais, logótipo, assinatura e layout PDF. Free exige Internet para edição; Premium permite trabalhar offline, sem anúncios, criar cópias privadas e partilhar PDF concluídos. As subscrições e o Drive ainda não estão ativos em produção nas versões de teste.","Não é necessário registar uma conta da aplicação. O Drive partilha PDF concluídos, não uma base de dados comum. Guarde as cópias JSON privadas separadamente; não importam bases Android."],
"cs": ["Vyberte jazyk, zákazníka, stavbu a typ zprávy. Zapište zjištění a uložte koncept. Přidejte fotografie, poznámky a výkresy s očíslovanými body. Vyberte jazyk a formát PDF, zkontrolujte náhled a uložte. Vyhledávejte zprávy a šablony; spojte zprávy stejné stavby s titulní stranou a obsahem.","Nastavte osobní údaje, logo, podpis a rozvržení PDF. Free vyžaduje internet pro úpravy; Premium umožňuje práci offline, bez reklam, soukromé zálohy a sdílení hotových PDF. Předplatné a Drive zatím nejsou v testovacích verzích aktivní pro produkci.","Registrace účtu aplikace není nutná. Drive sdílí hotová PDF, nikoli společnou databázi. Soukromé zálohy JSON ukládejte odděleně; neimportují databáze Android."],
"sk": ["Vyberte jazyk, zákazníka, stavbu a typ správy. Zapíšte zistenia a uložte koncept. Pridajte fotografie, poznámky a výkresy s očíslovanými bodmi. Vyberte jazyk a formát PDF, skontrolujte náhľad a uložte. Vyhľadávajte správy a šablóny; spojte správy rovnakej stavby s titulnou stranou a obsahom.","Nastavte osobné údaje, logo, podpis a rozloženie PDF. Free vyžaduje internet na úpravy; Premium umožňuje prácu offline, bez reklám, súkromné zálohy a zdieľanie hotových PDF. Predplatné a Drive ešte nie sú v testovacích verziách aktívne pre produkciu.","Registrácia účtu aplikácie nie je potrebná. Drive zdieľa hotové PDF, nie spoločnú databázu. Súkromné JSON zálohy ukladajte oddelene; neimportujú databázy Android."],
"hu": ["Válasszon nyelvet, ügyfelet, helyszínt és jelentéstípust. Rögzítse a megfigyeléseket és mentse a piszkozatot. Adjon hozzá fényképeket, jelöléseket és számozott pontokat tartalmazó terveket. Válassza ki a PDF nyelvét és papírméretét, ellenőrizze az előnézetet és mentse. Keressen jelentéseket és sablonokat; egyesítse az azonos helyszín jelentéseit fedőlappal és tartalomjegyzékkel.","Állítsa be a személyes adatokat, logót, aláírást és PDF-elrendezést. A Free szerkesztéshez internetet igényel; a Premium offline munkát, reklámmentességet, privát mentéseket és kész PDF-ek megosztását biztosítja. Az előfizetések és a Drive éles használata még nem aktív a tesztverziókban.","Nem szükséges alkalmazásfiókot regisztrálni. A Drive kész PDF-eket oszt meg, nem közös adatbázist. A privát JSON-mentéseket külön tárolja; nem importálnak Android-adatbázist."],
"ro": ["Alegeți limba, clientul, șantierul și tipul raportului. Înregistrați observațiile și salvați ciorna. Adăugați fotografii, marcaje și planuri cu puncte numerotate. Alegeți limba și formatul PDF, verificați previzualizarea și salvați. Căutați rapoarte și șabloane; combinați rapoartele aceluiași șantier cu copertă și cuprins.","Configurați datele personale, sigla, semnătura și aspectul PDF. Free necesită internet pentru editare; Premium oferă lucru offline, fără reclame, copii private și partajarea PDF-urilor finalizate. Abonamentele și Drive nu sunt încă activate pentru producție în versiunile de test.","Nu este necesar un cont al aplicației. Drive partajează PDF-uri finalizate, nu o bază comună. Păstrați separat copiile JSON private; acestea nu importă baze Android."],
"bg": ["Изберете език, клиент, обект и вид отчет. Запишете наблюденията и черновата. Добавете снимки, означения и чертежи с номерирани точки. Изберете език и формат на PDF, прегледайте и запазете. Търсете отчети и шаблони; обединете отчетите от един обект с титулна страница и съдържание.","Настройте лични данни, лого, подпис и оформление на PDF. Free изисква интернет за редактиране; Premium предлага офлайн работа, без реклами, лични копия и споделяне на готови PDF. Абонаментите и Drive все още не са активирани за производствена употреба в тестовите версии.","Не се изисква регистрация на акаунт. Drive споделя готови PDF, не обща база. Съхранявайте личните JSON копия отделно; те не импортират Android бази."],
"hr": ["Odaberite jezik, klijenta, objekt i vrstu izvješća. Unesite zapažanja i spremite nacrt. Dodajte fotografije, oznake i nacrte s numeriranim točkama. Odaberite jezik i format PDF-a, pregledajte i spremite. Pretražujte izvješća i predloške; spojite izvješća istog objekta s naslovnicom i sadržajem.","Postavite osobne podatke, logotip, potpis i izgled PDF-a. Free zahtijeva internet za uređivanje; Premium omogućuje rad izvan mreže, bez oglasa, privatne kopije i dijeljenje gotovih PDF-ova. Pretplate i Drive još nisu aktivirani za produkciju u testnim verzijama.","Registracija računa aplikacije nije potrebna. Drive dijeli gotove PDF-ove, ne zajedničku bazu. Privatne JSON kopije čuvajte odvojeno; ne uvoze Android baze."],
"sl": ["Izberite jezik, naročnika, objekt in vrsto poročila. Zapišite ugotovitve in shranite osnutek. Dodajte fotografije, oznake in načrte z oštevilčenimi točkami. Izberite jezik in format PDF, preverite predogled in shranite. Poiščite poročila in predloge; združite poročila istega objekta z naslovnico in kazalom.","Nastavite osebne podatke, logotip, podpis in postavitev PDF. Free za urejanje potrebuje internet; Premium omogoča delo brez povezave, brez oglasov, zasebne kopije in deljenje končanih PDF. Naročnine in Drive še niso aktivirani za produkcijo v testnih različicah.","Registracija računa aplikacije ni potrebna. Drive deli končane PDF, ne skupne baze. Zasebne JSON kopije hranite ločeno; ne uvažajo baz Android."],
"el": ["Επιλέξτε γλώσσα, πελάτη, έργο και τύπο αναφοράς. Καταγράψτε παρατηρήσεις και αποθηκεύστε το πρόχειρο. Προσθέστε φωτογραφίες, σημάνσεις και σχέδια με αριθμημένα σημεία. Επιλέξτε γλώσσα και μέγεθος PDF, ελέγξτε την προεπισκόπηση και αποθηκεύστε. Αναζητήστε αναφορές και πρότυπα· συνδυάστε αναφορές του ίδιου έργου με εξώφυλλο και περιεχόμενα.","Ρυθμίστε προσωπικά στοιχεία, λογότυπο, υπογραφή και διάταξη PDF. Το Free απαιτεί διαδίκτυο για επεξεργασία· το Premium προσφέρει εργασία εκτός σύνδεσης, χωρίς διαφημίσεις, ιδιωτικά αντίγραφα και κοινή χρήση ολοκληρωμένων PDF. Συνδρομές και Drive δεν έχουν ενεργοποιηθεί ακόμη για παραγωγική χρήση στις δοκιμαστικές εκδόσεις.","Δεν απαιτείται εγγραφή λογαριασμού εφαρμογής. Το Drive μοιράζεται ολοκληρωμένα PDF, όχι κοινή βάση δεδομένων. Φυλάξτε χωριστά τα ιδιωτικά αντίγραφα JSON· δεν εισάγουν βάσεις Android."],
"uk": ["Виберіть мову, замовника, об’єкт і тип звіту. Запишіть спостереження та збережіть чернетку. Додайте фотографії, позначки та креслення з нумерованими точками. Виберіть мову й формат PDF, перевірте попередній перегляд і збережіть. Шукайте звіти й шаблони; об’єднайте звіти одного об’єкта з титульною сторінкою та змістом.","Налаштуйте особисті дані, логотип, підпис і оформлення PDF. Free потребує інтернету для редагування; Premium додає офлайн-роботу, відсутність реклами, приватні копії та обмін готовими PDF. Підписки й Drive ще не активовані для робочого використання в тестових версіях.","Реєстрація облікового запису застосунку не потрібна. Drive обмінюється готовими PDF, а не спільною базою. Зберігайте приватні JSON-копії окремо; вони не імпортують бази Android."]]
    private static let names: [String:String] = ["en": "English",
"fi": "Suomi",
"ru": "Русский",
"sv": "Svenska",
"nb": "Norsk",
"da": "Dansk",
"et": "Eesti",
"lv": "Latviešu",
"lt": "Lietuvių",
"de": "Deutsch",
"fr": "Français",
"es": "Español",
"it": "Italiano",
"pl": "Polski",
"nl": "Nederlands",
"pt": "Português",
"cs": "Čeština",
"sk": "Slovenčina",
"hu": "Magyar",
"ro": "Română",
"bg": "Български",
"hr": "Hrvatski",
"sl": "Slovenščina",
"el": "Ελληνικά",
"uk": "Українська"]
    private static let pickerLabels: [String:String] = ["en": "Language",
"fi": "Kieli",
"ru": "Язык",
"sv": "Språk",
"nb": "Språk",
"da": "Sprog",
"et": "Keel",
"lv": "Valoda",
"lt": "Kalba",
"de": "Sprache",
"fr": "Langue",
"es": "Idioma",
"it": "Lingua",
"pl": "Język",
"nl": "Taal",
"pt": "Idioma",
"cs": "Jazyk",
"sk": "Jazyk",
"hu": "Nyelv",
"ro": "Limbă",
"bg": "Език",
"hr": "Jezik",
"sl": "Jezik",
"el": "Γλώσσα",
"uk": "Мова"]
    private var code:String {Self.instructions[selected] != nil ? selected : Self.instructions[language] != nil ? language : "en"}
    var body:some View {
        List {
            Section {
                Picker(Self.pickerLabels[code] ?? "Language",selection:Binding(get:{code},set:{selected=$0})) {
                    ForEach(Self.names.keys.sorted(),id:\.self) {Text(Self.names[$0] ?? $0).tag($0)}
                }
            }
            Section {
                ForEach(Array((Self.instructions[code] ?? []).enumerated()),id:\.offset) { index, paragraph in
                    HStack(alignment:.top,spacing:10) {
                        Text(String(index+1)+".").font(.headline).foregroundStyle(.secondary)
                        Text(verbatim: paragraph).fixedSize(horizontal:false,vertical:true)
                    }.padding(.vertical,4)
                }
            }
        }.navigationTitle(Self.title(language))
    }
}
