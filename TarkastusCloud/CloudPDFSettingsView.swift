import SwiftUI
import PDFKit

struct CloudPDFSettingsView: View {
    @EnvironmentObject private var store: LocalReportStore
    let language: String
    @AppStorage(CloudPDFOptions.paperKey) private var paper = CloudPDFPaper.a4.rawValue
    @AppStorage(CloudPDFOptions.countKey) private var count = 4
    @AppStorage(CloudPDFOptions.qualityKey) private var quality = CloudPDFQuality.ordinary.rawValue
    var body: some View {
        Form {
            PDFLanguagePicker()
            Picker(CloudPDFWords.paper(language), selection: $paper) {
                ForEach(CloudPDFPaper.allCases) { Text($0.rawValue).tag($0.rawValue) }
            }
            Picker(CloudPDFWords.count(language), selection: $count) {
                ForEach(CloudPDFOptions.photoCounts, id: \.self) { Text(String($0)).tag($0) }
            }
            Picker(CloudPDFWords.quality(language), selection: $quality) {
                ForEach(CloudPDFQuality.allCases) { Text($0.title(language)).tag($0.rawValue) }
            }.accessibilityIdentifier("settings-pdf-photo-quality")
            NavigationLink {
                CloudLayoutDefaultsView(language:language,layout:store.archive.settings.pdfLayout ?? CloudPDFLayout())
            } label: { Text(CloudPlacementWords.text(0,language)) }
        }.navigationTitle(CloudPDFWords.settings(language))
    }
}
struct CloudPDFPreviewItem: Identifiable {
    var id: URL { url }
    let url: URL
}
struct CloudPDFPreview: View {
    let url: URL
    let language: String
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            CloudPDFKitView(url: url)
                .navigationTitle(CloudPDFWords.preview(language))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } } }
        }
        .onDisappear { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
    }
}
private struct CloudPDFKitView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let v = PDFView()
        v.autoScales = true
        v.displayMode = .singlePageContinuous
        v.displayDirection = .vertical
        v.document = PDFDocument(url: url)
        return v
    }
    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url { uiView.document = PDFDocument(url: url) }
    }
}

private struct CloudLayoutDefaultsView: View {
    @EnvironmentObject private var store:LocalReportStore
    @Environment(\.dismiss) private var dismiss
    let language:String
    @State var layout:CloudPDFLayout
    var body:some View {
        Form { CloudLayoutFields(language:language,layout:$layout) }
            .navigationTitle(CloudPlacementWords.text(0,language))
            .toolbar { Button("Tallenna") {
                var settings=store.archive.settings
                settings.pdfLayout=layout
                if store.saveSettings(settings) { dismiss() }
            } }
    }
}
struct CloudLayoutFields: View {
    let language:String
    @Binding var layout:CloudPDFLayout
    var body:some View {
        Toggle(CloudPlacementWords.text(9,language),isOn:$layout.pageNumbers)
        ForEach(CloudPDFField.allCases,id:\.self) { field in
            DisclosureGroup(PDFTranslation.label(field.label,language:language)) {
                Toggle(CloudPlacementWords.text(1,language),isOn:Binding(
                    get:{layout.placement(field) != nil},
                    set:{layout.set(field,$0 ? CloudPDFLayout.suggested(field) : nil)}
                ))
                if layout.placement(field) != nil {
                    Toggle(CloudPlacementWords.text(2,language),isOn:binding(field,\.enabled))
                    if layout.placement(field)?.enabled == true {
                        Toggle(CloudPlacementWords.text(3,language),isOn:binding(field,\.right))
                        Toggle(CloudPlacementWords.text(4,language),isOn:binding(field,\.bottom))
                        Picker(CloudPlacementWords.text(5,language),selection:binding(field,\.pages)) {
                            Text(CloudPlacementWords.text(6,language)).tag(CloudPDFPages.all)
                            Text(CloudPlacementWords.text(7,language)).tag(CloudPDFPages.first)
                            Text(CloudPlacementWords.text(8,language)).tag(CloudPDFPages.last)
                        }
                    }
                }
            }
        }
    }
    private func binding<T>(_ field:CloudPDFField,_ key:WritableKeyPath<CloudPDFPlacement,T>)->Binding<T> {
        Binding(get:{(layout.placement(field) ?? CloudPDFLayout.suggested(field))[keyPath:key]},set:{value in
            var p=layout.placement(field) ?? CloudPDFLayout.suggested(field)
            p[keyPath:key]=value
            layout.set(field,p)
        })
    }
}
enum CloudPlacementWords {
    static func text(_ i:Int,_ l:String)->String {
        let codes=["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let rows=[
          ["Field placement","Custom placement","Include in PDF","Right","Bottom","Pages","All","First","Last","Page numbers"],
          ["Kenttien sijainti","Mukautettu sijainti","Sisällytä PDF:ään","Oikealla","Alhaalla","Sivut","Kaikki","Ensimmäinen","Viimeinen","Sivunumerot"],
          ["Fältplacering","Anpassad placering","Inkludera i PDF","Höger","Nederst","Sidor","Alla","Första","Sista","Sidnummer"],
          ["Feltplassering","Egendefinert plassering","Inkluder i PDF","Høyre","Nederst","Sider","Alle","Første","Siste","Sidenummer"],
          ["Feltplacering","Tilpasset placering","Medtag i PDF","Højre","Nederst","Sider","Alle","Første","Sidste","Sidenumre"],
          ["Väljade asukoht","Kohandatud asukoht","Lisa PDF-i","Paremal","All","Lehed","Kõik","Esimene","Viimane","Leheküljenumbrid"],
          ["Lauku novietojums","Pielāgots novietojums","Iekļaut PDF","Pa labi","Apakšā","Lapas","Visas","Pirmā","Pēdējā","Lapu numuri"],
          ["Laukų vieta","Pasirinktinė vieta","Įtraukti į PDF","Dešinėje","Apačioje","Puslapiai","Visi","Pirmas","Paskutinis","Puslapių numeriai"],
          ["Расположение реквизитов","Настроить расположение","Выводить в PDF","Справа","Снизу","Страницы","Все","Первая","Последняя","Номера страниц"],
          ["Feldposition","Eigene Position","In PDF aufnehmen","Rechts","Unten","Seiten","Alle","Erste","Letzte","Seitenzahlen"],
          ["Position des champs","Position personnalisée","Inclure dans le PDF","À droite","En bas","Pages","Toutes","Première","Dernière","Numéros de page"],
          ["Posición de campos","Posición personalizada","Incluir en PDF","Derecha","Abajo","Páginas","Todas","Primera","Última","Números de página"],
          ["Posizione campi","Posizione personalizzata","Includi nel PDF","Destra","In basso","Pagine","Tutte","Prima","Ultima","Numeri di pagina"],
          ["Położenie pól","Własne położenie","Uwzględnij w PDF","Prawo","Dół","Strony","Wszystkie","Pierwsza","Ostatnia","Numery stron"],
          ["Veldpositie","Aangepaste positie","Opnemen in PDF","Rechts","Onder","Pagina's","Alle","Eerste","Laatste","Paginanummers"],
          ["Posição dos campos","Posição personalizada","Incluir no PDF","Direita","Em baixo","Páginas","Todas","Primeira","Última","Números de página"],
          ["Umístění polí","Vlastní umístění","Zahrnout do PDF","Vpravo","Dole","Stránky","Všechny","První","Poslední","Čísla stránek"],
          ["Umiestnenie polí","Vlastné umiestnenie","Zahrnúť do PDF","Vpravo","Dole","Strany","Všetky","Prvá","Posledná","Čísla strán"],
          ["Mezők elhelyezése","Egyéni elhelyezés","Beillesztés PDF-be","Jobb","Alul","Oldalak","Mind","Első","Utolsó","Oldalszámok"],
          ["Poziția câmpurilor","Poziție personalizată","Include în PDF","Dreapta","Jos","Pagini","Toate","Prima","Ultima","Numere de pagină"],
          ["Позиция на полетата","Персонализирана позиция","Включи в PDF","Вдясно","Долу","Страници","Всички","Първа","Последна","Номера на страници"],
          ["Položaj polja","Prilagođeni položaj","Uključi u PDF","Desno","Dolje","Stranice","Sve","Prva","Zadnja","Brojevi stranica"],
          ["Položaj polj","Položaj po meri","Vključi v PDF","Desno","Spodaj","Strani","Vse","Prva","Zadnja","Številke strani"],
          ["Θέση πεδίων","Προσαρμοσμένη θέση","Συμπερίληψη στο PDF","Δεξιά","Κάτω","Σελίδες","Όλες","Πρώτη","Τελευταία","Αριθμοί σελίδων"],
          ["Розташування реквізитів","Власне розташування","Виводити в PDF","Праворуч","Знизу","Сторінки","Усі","Перша","Остання","Номери сторінок"]
        ]
        return rows[codes.firstIndex(of:l) ?? 0][i]
    }
}
