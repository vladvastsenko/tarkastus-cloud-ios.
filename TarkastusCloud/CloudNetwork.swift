import SwiftUI
import Network

enum CloudNetworkStatus: Equatable {
    case checking, online, offline
}

@MainActor
final class CloudNetwork: ObservableObject {
    @Published private(set) var status: CloudNetworkStatus = .checking
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "fi.vladi.tarkastuscloud.network")
    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let status: CloudNetworkStatus = path.status == .satisfied ? .online : .offline
            Task { @MainActor in self?.status = status }
        }
        monitor.start(queue: queue)
    }
    deinit { monitor.cancel() }
}

// Keep the navigation tree alive when the network drops, so an unsaved draft
// remains intact. Premium remains usable without any network.
struct CloudNetworkGate<Content: View>: View {
    @EnvironmentObject private var network: CloudNetwork
    @EnvironmentObject private var premium: CloudPremium
    @AppStorage("appLanguage") private var language = "en"
    @State private var showPremium = false
    @State private var showArchive = false
    @ViewBuilder var content: () -> Content

    private var blocked: Bool { !premium.hasPremium && network.status != .online }
    var body: some View {
        ZStack {
            content()
                .disabled(blocked)
                .accessibilityHidden(blocked)
                .allowsHitTesting(!blocked)
            if blocked {
                VStack(spacing: 18) {
                    Image(systemName: network.status == .checking ? "wifi" : "wifi.slash")
                        .font(.system(size: 44))
                        .foregroundStyle(CloudBrand.accent)
                    if network.status == .checking {
                        ProgressView()
                    } else {
                        Text(words[0]).font(.title2.bold())
                        Text(words[1]).multilineTextAlignment(.center)
                    }
                    Button { showArchive = true } label: { Label("PDF", systemImage: "folder") }
                        .buttonStyle(.bordered)
                    Button {
                        showPremium = true
                    } label: {
                        Label { Text(verbatim: "Premium") } icon: { Image(systemName: "crown") }
                    }.buttonStyle(.borderedProminent)
                }
                .padding(32)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(uiColor: .systemBackground).ignoresSafeArea())
            }
        }
        .sheet(isPresented: $showArchive) {
            NavigationStack {
                PDFArchiveView()
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Back") { showArchive = false } } }
            }
        }
        .sheet(isPresented: $showPremium) {
            NavigationStack {
                CloudPremiumView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Back") { showPremium = false }
                        }
                    }
            }
        }
    }

    private var words: [String] {
        let translations: [String: [String]] = [
            "en": ["Internet connection required", "Free requires a connection. Reconnect to continue, or use Premium for offline work. Your open draft is preserved."],
            "fi": ["Internet-yhteys tarvitaan", "Free vaatii yhteyden. Jatka yhdistämällä verkkoon tai käytä Premiumia offline-työhön. Avoin luonnos säilyy."],
            "ru": ["Требуется интернет", "Для Free необходимо подключение. Подключитесь к сети или используйте Premium для работы без интернета. Открытый черновик сохранён в памяти."],
            "et": ["Internetiühendus on vajalik", "Free vajab ühendust. Jätkamiseks ühendu võrku või kasuta võrguühenduseta tööks Premiumi. Avatud mustand säilib."],
            "sv": ["Internetanslutning krävs", "Free kräver anslutning. Anslut igen eller använd Premium för offlinearbete. Det öppna utkastet finns kvar."],
            "nb": ["Internettforbindelse kreves", "Free krever tilkobling. Koble til igjen eller bruk Premium for frakoblet arbeid. Det åpne utkastet beholdes."],
            "da": ["Internetforbindelse påkrævet", "Free kræver forbindelse. Tilslut igen eller brug Premium til offlinearbejde. Det åbne kladde bevares."],
            "lv": ["Nepieciešams interneta savienojums", "Free nepieciešams savienojums. Atjaunojiet savienojumu vai izmantojiet Premium darbam bezsaistē. Atvērtais melnraksts tiek saglabāts."],
            "fr": ["Connexion Internet requise", "Free nécessite une connexion. Reconnectez-vous pour continuer ou utilisez Premium pour travailler hors ligne. Votre brouillon ouvert est conservé."],
            "es": ["Se requiere conexión a Internet", "Free requiere conexión. Vuelve a conectarte para continuar o usa Premium para trabajar sin conexión. Se conserva el borrador abierto."],
            "it": ["Connessione Internet richiesta", "Free richiede una connessione. Riconnettiti per continuare oppure usa Premium per lavorare offline. La bozza aperta viene conservata."],
            "pl": ["Wymagane połączenie z Internetem", "Free wymaga połączenia. Połącz się ponownie, aby kontynuować, lub użyj Premium do pracy offline. Otwarty szkic zostaje zachowany."],
            "nl": ["Internetverbinding vereist", "Free vereist een verbinding. Maak opnieuw verbinding om door te gaan of gebruik Premium om offline te werken. Uw geopende concept blijft behouden."],
            "pt": ["Ligação à Internet necessária", "Free requer uma ligação. Volte a ligar-se para continuar ou utilize Premium para trabalhar offline. O rascunho aberto é preservado."],
            "cs": ["Je vyžadováno připojení k internetu", "Free vyžaduje připojení. Připojte se znovu nebo použijte Premium pro práci offline. Otevřený koncept zůstane zachován."],
            "sk": ["Vyžaduje sa pripojenie k internetu", "Free vyžaduje pripojenie. Pripojte sa znova alebo použite Premium na prácu offline. Otvorený koncept zostane zachovaný."],
            "hu": ["Internetkapcsolat szükséges", "A Free kapcsolódást igényel. Csatlakozzon újra, vagy használja a Premiumot offline munkához. A megnyitott piszkozat megmarad."],
            "ro": ["Este necesară o conexiune la internet", "Free necesită o conexiune. Reconectați-vă pentru a continua sau utilizați Premium pentru lucrul offline. Ciorna deschisă este păstrată."],
            "bg": ["Необходима е интернет връзка", "Free изисква връзка. Свържете се отново или използвайте Premium за работа офлайн. Отворената чернова се запазва."],
            "hr": ["Potrebna je internetska veza", "Free zahtijeva vezu. Ponovno se povežite ili koristite Premium za rad izvan mreže. Otvoreni nacrt ostaje sačuvan."],
            "sl": ["Potrebna je internetna povezava", "Free zahteva povezavo. Znova se povežite ali uporabite Premium za delo brez povezave. Odprti osnutek ostane ohranjen."],
            "el": ["Απαιτείται σύνδεση στο διαδίκτυο", "Το Free απαιτεί σύνδεση. Συνδεθείτε ξανά ή χρησιμοποιήστε το Premium για εργασία εκτός σύνδεσης. Το ανοιχτό πρόχειρο διατηρείται."],
            "uk": ["Потрібне підключення до інтернету", "Free потребує з’єднання. Підключіться знову або використовуйте Premium для роботи офлайн. Відкрита чернетка зберігається."],
            "de": ["Internetverbindung erforderlich", "Free benötigt eine Verbindung. Stellen Sie die Verbindung wieder her oder verwenden Sie Premium für die Offline-Arbeit. Ihr geöffneter Entwurf bleibt erhalten."],
            "lt": ["Reikalingas interneto ryšys", "Free reikia ryšio. Prisijunkite arba naudokite Premium darbui neprisijungus. Atvertas juodraštis išlieka."]
        ]
        return translations[language] ?? translations["en"]!
    }
}
