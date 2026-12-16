import SwiftUI
import GoogleSignIn

@main
struct TarkastusCloudApp: App {
    @StateObject private var store = LocalReportStore()
    @StateObject private var premium = CloudPremium()
    @StateObject private var network = CloudNetwork()
    @StateObject private var ads = CloudAds()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("appLanguage") private var appLanguage = "en"
    @State private var archiveQuery = ""
    @State private var removingReport: GeneralInspectionReport?
    @State private var confirmReportRemoval = false
    var body: some Scene {
        WindowGroup {
            LanguageGate(personalName: store.archive.settings.inspectorName) {
            BiometricGate {
            CloudNetworkGate {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Choose the type of report to create.")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(CloudHomePalette.ink(colorScheme))
                        ForEach(UniversalReportType.allCases) { type in
                            NavigationLink {
                                GeneralDraftView(report: GeneralInspectionReport(reportType: type.rawValue))
                            } label: {
                                Label(type.title(language: appLanguage), systemImage: type.homeSymbol)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(CloudHomePalette.ink(colorScheme))
                                    .labelStyle(CloudHomeLabelStyle())
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                                    .padding(.horizontal, 16)
                                    .background(CloudHomePalette.card(colorScheme), in: RoundedRectangle(cornerRadius: 12))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(CloudHomePalette.border(colorScheme), lineWidth: 1)
                                            .allowsHitTesting(false)
                                    }
                                    .contentShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .buttonStyle(CloudHomeCardStyle())
                            .accessibilityIdentifier("new-report-" + type.rawValue)
                        }
                    }
                    .frame(maxWidth: 760)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                }
                .background(CloudHomePalette.canvas(colorScheme).ignoresSafeArea())
                .toolbarBackground(CloudHomePalette.header(colorScheme), for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .safeAreaInset(edge: .bottom) {
                    if CloudAds.allowed(premium, network) && ads.ready {
                        CloudTestBanner().frame(width: 320, height: 50)
                            .frame(maxWidth: .infinity)
                    }
                }
                .task(id: CloudAds.allowed(premium, network)) {
                    await ads.prepare(premium: premium, network: network)
                    await ads.showPending(premium: premium, network: network)
                }
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        NavigationLink {
                            List {
                    NavigationLink("PDF") { PDFArchiveView() }
                    Section("Mallit") {
                        CloudTemplateTransferView(language: appLanguage)
                        ForEach(store.archive.general.filter { !$0.templateName.isEmpty && matches($0) }, id: \.id) { template in
                            NavigationLink(template.templateName) {
                                GeneralDraftView(report: newDraft(template))
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { removingReport = template; confirmReportRemoval = true } label: {
                                    Label(UniversalEditorLabel.remove.text(appLanguage), systemImage: "trash")
                                }
                            }
                        }
                    }
                    NavigationLink { CloudCollectionView(language: appLanguage) } label: {
                        Label(CloudCollectionWords.title(appLanguage), systemImage: "doc.on.doc")
                    }
                    Section("Tallennetut") {
                        ForEach(store.archive.general.filter { $0.templateName.isEmpty && matches($0) }, id: \.id) { report in
                            NavigationLink {
                                GeneralDraftView(report: report)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(report.title(language: appLanguage))
                                    Text(report.siteAddress.isEmpty ? report.createdAt : report.siteAddress).font(.caption)
                                }
                            }
                            .accessibilityLabel(Text(report.title(language: appLanguage)))
                            .accessibilityValue(Text(report.siteAddress.isEmpty ? report.createdAt : report.siteAddress))
                            .accessibilityIdentifier("archive-report-" + report.id)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { removingReport = report; confirmReportRemoval = true } label: {
                                    Label(UniversalEditorLabel.remove.text(appLanguage), systemImage: "trash")
                                }
                            }
                        }
                    }

                            }.navigationTitle("Archive")
                                .searchable(text: $archiveQuery, prompt: Text(CloudReportSearch.title(appLanguage)))
                                .confirmationDialog(UniversalEditorLabel.remove.text(appLanguage) + "?", isPresented: $confirmReportRemoval, titleVisibility: .visible) {
                                    Button(UniversalEditorLabel.remove.text(appLanguage), role: .destructive) {
                                        if let report = removingReport, premium.hasPremium || network.status == .online {
                                            var next = store.archive
                                            next.general.removeAll { $0.id == report.id }
                                            _ = store.commit(next)
                                        }
                                        removingReport = nil
                                    }
                                    Button("Cancel", role: .cancel) { removingReport = nil }
                                } message: { Text(removingReport?.templateName.isEmpty == false ? removingReport?.templateName ?? "" : removingReport?.title(language: appLanguage) ?? "") }
                                .onAppear { store.refreshArchiveView() }
                                .onDisappear { archiveQuery = "" }
                        } label: { Image(systemName: "folder") }
                        .accessibilityIdentifier("home-archive")
                    }
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Image("CloudHeaderIcon").resizable().scaledToFit().frame(width: 32, height: 32)
                            .accessibilityLabel(Text("Tarkastus Cloud"))
                    }
                }
                .tint(CloudHomePalette.accent(colorScheme))
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        NavigationLink { CloudPremiumView() } label: {
                            Image(systemName: premium.hasPremium ? "crown.fill" : "crown")
                                .foregroundStyle(premium.hasPremium ? Color.orange : Color.secondary)
                                .accessibilityLabel(Text(verbatim: premium.hasPremium ? "Premium" : "Free"))
                        }
                        NavigationLink(destination: SettingsView(settings: store.archive.settings)) { Image(systemName: "gearshape") }
                    }
                }
                .alert("Error", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
                    Button("OK") { store.errorMessage = nil }
                } message: { Text(store.errorMessage ?? "") }
            }
            }
            }
            }
            .environmentObject(store)
            .environmentObject(ads)
            .environmentObject(network)
            .environmentObject(premium)
            .task { await premium.start() }
            .onChange(of: scenePhase) { phase in
                if phase == .active { Task { await premium.refresh() } }
            }
            .onOpenURL { url in
#if DEBUG
                _ = GIDSignIn.sharedInstance.handle(url)
#endif
            }
        }
    }
    private func matches(_ report: GeneralInspectionReport) -> Bool {
        CloudReportSearch.matches(archiveQuery, fields: [
            report.customerName, report.siteName, report.siteAddress, report.customerAddress,
            report.documentTitle ?? "", report.templateName, report.inspectorName,
            report.clientOrRepresentative, report.folderPath, report.title(language: appLanguage),
            report.kind.title(language: appLanguage)
        ] + CloudReportSearch.dateFields(report.createdAt) + CloudReportSearch.dateFields(report.inspectionDate))
    }
}

struct ReportDraftView: View {
    @EnvironmentObject private var store: LocalReportStore
    @State private var exported: URL?
    @State private var templateName = ""
    @State var report: InspectionReport
    var body: some View {
        Form {
            Picker("PDF language", selection: $report.pdfLanguage) {
                Text("Default").tag("")
                ForEach(AppLanguage.allCases) { item in Text(item.name).tag(item.rawValue) }
            }
            Section("Asiakas ja kohde") {
                Picker("Asiakas", selection: $report.customerId) {
                    Text("—").tag("")
                    ForEach(store.archive.customers, id: \.id) { customer in
                        Text(customer.name).tag(customer.id)
                    }
                }
                .onChange(of: report.customerId) { id in
                    report.siteId = ""
                    if let customer = store.archive.customers.first(where: { $0.id == id }) {
                        report.customerName = customer.name
                        report.customerBusinessId = customer.businessId
                        report.customerAddress = customer.address
                        report.customerPostalCode = customer.postalCode
                        report.customerCity = customer.city
                        report.clientOrRepresentative = customer.contactPerson.isEmpty ? customer.name : customer.contactPerson
                        report.clientPhone = customer.phone
                        report.clientEmail = customer.email
                    }
                }
                Picker("Kohde", selection: $report.siteId) {
                    Text("—").tag("")
                    ForEach(store.archive.sites.filter { $0.customerId == report.customerId }, id: \.id) { site in
                        Text(site.name + (site.address.isEmpty ? "" : " – " + site.address)).tag(site.id)
                    }
                }
                .onChange(of: report.siteId) { id in
                    if let site = store.archive.sites.first(where: { $0.id == id }) {
                        report.siteName = site.name
                        report.siteAddress = site.address
                    }
                }
            }
            TextField("Kohde", text: $report.siteAddress)
            TextField("Tilaaja", text: $report.clientOrRepresentative)
            TextField("Asentaja", text: $report.installerName)
            Section("Työmaa ja osapuolet") {
            TextField("Kohteen nimi", text: $report.siteName)
            TextField("Tilaajan puhelin", text: $report.clientPhone)
            TextField("Tilaajan sähköposti", text: $report.clientEmail)
            TextField("Asentajan sertifikaatti", text: $report.installerCertificateNumber)
            TextField("Asentajan puhelin", text: $report.installerPhone)
            TextField("Asentajan sähköposti", text: $report.installerEmail)
            TextField("Työn aloitus", text: $report.workStartDate)
            TextField("Työn päättyminen", text: $report.workEndDate)
            }
            Section("Alustat ja työolosuhteet") {
            TextField("Seinäalusta", text: $report.wallSubstrate)
            TextField("Lattia-alusta", text: $report.floorSubstrate)
            TextField("Lämpötila °C", text: $report.roomTemperatureC)
            TextField("Ilman kosteus %", text: $report.relativeHumidityPercent)
            TextField("Alustan kosteus %", text: $report.substrateMoisturePercent)
                Toggle("Työohjeet annettu ja luettu", isOn: $report.workInstructionsProvidedAndRead)
            }
            Section("Tuotteet") {
                Picker("Tuoteperhe", selection: Binding(get: {
                    report.materials.first(where: { $0.category == "Vedeneriste" })?.manufacturer ?? ""
                }, set: { manufacturer in
                    for i in report.materials.indices where MaterialCatalog.familyCategories.contains(report.materials[i].category) {
                        if report.materials[i].manufacturer != manufacturer {
                            report.materials[i].manufacturer = manufacturer
                            report.materials[i].productName = ""
                        }
                    }
                    refreshWaterproofingSpecs()
                })) {
                    ForEach(MaterialCatalog.manufacturers, id: \.self) { Text($0).tag($0) }
                }
                ForEach($report.materials, id: \.id) { $material in
                    DisclosureGroup(AppMessage.text(material.category) + (material.surface.isEmpty ? "" : " " + AppMessage.text(material.surface))) {
                        if !MaterialCatalog.familyCategories.contains(material.category) {
                            TextField("Valmistaja", text: $material.manufacturer)
                        } else {
                            Text(material.manufacturer)
                        }
                        let products = MaterialCatalog.productsFor(material.category, manufacturer: material.manufacturer)
                        if !products.isEmpty {
                            Picker("Tuote", selection: $material.productName) {
                                Text("—").tag("")
                                if !material.productName.isEmpty && !products.contains(where: { $0.name == material.productName }) {
                                    Text(material.productName).tag(material.productName)
                                }
                                ForEach(products.map(\.name), id: \.self) { Text($0).tag($0) }
                            }
                        }
                        TextField("Tuote / muu", text: $material.productName)
                        TextField("Lisätiedot", text: $material.notes)
                    }
                }
            }
            .onChange(of: report.materials) { _ in refreshWaterproofingSpecs() }
            Section("Rakenteet ja mitat") {
            TextField("Lattialämmitys", text: $report.floorHeating)
            TextField("Kynnys / kaivo mm", text: $report.thresholdOrDrainLiftMm)
            TextField("Lattian kaadot", text: $report.floorSlopes)
            TextField("Seinä m²", text: $report.wallAreaM2)
            TextField("Seinän vaadittu menekki", text: $report.wallRequiredWaterproofingConsumptionPerM2)
            TextField("Seinän menekki l", text: $report.wallWaterproofingConsumptionLitres)
            TextField("Lattia m²", text: $report.floorAreaM2)
            TextField("Lattian vaadittu menekki", text: $report.floorRequiredWaterproofingConsumptionPerM2)
            TextField("Lattian menekki l", text: $report.floorWaterproofingConsumptionLitres)
            TextField("Seinän kuivakalvo mm", text: $report.wallDryFilmThicknessMm)
            TextField("Seinän vähimmäispaksuus mm", text: $report.wallRequiredMinimumThicknessMm)
            TextField("Lattian kuivakalvo mm", text: $report.floorDryFilmThicknessMm)
            TextField("Lattian vähimmäispaksuus mm", text: $report.floorRequiredMinimumThicknessMm)
            }
            Section("Tarkastus") {
                Picker("Tulos", selection: $report.inspectionResult) {
                    Text("—").tag("")
                    Text("Hyväksytty").tag("Hyväksytty")
                    Text("Hylätty").tag("Hylätty")
                }
                TextField("Tarkastuspäivä", text: $report.inspectionDate)
                TextField("Lisätiedot", text: $report.additionalNotes, axis: .vertical)
            }
            PhotoAttachmentView(paths: Binding(get: { report.photos.map(\.filePath) }, set: { paths in
                report.photos = paths.map { path in report.photos.first(where: { $0.filePath == path }) ?? ReportPhoto(filePath: path) }
            }))
        }
        .navigationTitle("Valvontapöytäkirja")
        .toolbar { Button("Tallenna") { applySettings(); _ = store.save(report) } }
        .safeAreaInset(edge: .top) {
            HStack {
                TextField("Mallin nimi", text: $templateName)
                Button("Tallenna malliksi") {
                    applySettings()
                    var template = report
                    template.id = UUID().uuidString.lowercased()
                    template.templateName = templateName.trimmingCharacters(in: .whitespacesAndNewlines)
                    if store.save(template) { templateName = "" }
                }.disabled(templateName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.padding().background(.regularMaterial)
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button("Luo PDF") {
                    applySettings()
                    guard store.save(report) else { return }
                    do { exported = try ReportPDF.export(report) }
                    catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
                }
                if let exported { ShareLink(item: exported) { Label("Jaa PDF", systemImage: "square.and.arrow.up") } }
            }.padding().frame(maxWidth: .infinity).background(.regularMaterial)
        }
    }
    private func refreshWaterproofingSpecs() {
        let entries = report.materials.filter { $0.category == "Vedeneriste" }
        let key = entries.map { $0.surface + ":" + $0.manufacturer + ":" + $0.productName }.joined(separator: "|")
        guard key != report.waterproofingSpecProductKey else { return }
        report.waterproofingSpecProductKey = key
        let wall = entries.first { $0.surface == "Seinä" }.flatMap { MaterialCatalog.spec($0.manufacturer, $0.productName) }
        let floor = entries.first { $0.surface == "Lattia" }.flatMap { MaterialCatalog.spec($0.manufacturer, $0.productName) }
        report.wallRequiredWaterproofingConsumptionPerM2 = wall?.wallConsumption ?? ""
        report.floorRequiredWaterproofingConsumptionPerM2 = floor?.floorConsumption ?? ""
        report.wallRequiredMinimumThicknessMm = wall?.wallThickness ?? ""
        report.floorRequiredMinimumThicknessMm = floor?.floorThickness ?? ""
        report.waterproofingSpecSource = Array(Set([wall?.source, floor?.source].compactMap { $0 })).sorted().joined(separator: "\n")
    }
    private func applySettings() {
        if report.pdfLanguage.isEmpty { report.pdfLanguage = UserDefaults.standard.string(forKey: "defaultPDFLanguage") ?? "en" }
        guard !report.settingsSnapshotCreated else { return }
        let settings = store.archive.settings
        report.logoPath = settings.logoPath
        report.headerText = settings.headerText
        report.footerText = settings.footerText
        report.inspectorName = settings.inspectorName
        report.inspectorCertificateNumber = settings.inspectorCertificateNumber
        report.inspectorPhone = settings.inspectorPhone
        report.inspectorEmail = settings.inspectorEmail
        report.signatureImagePath = settings.signatureImagePath
        report.signatureStrokes = settings.signatureStrokes
        report.settingsSnapshotCreated = true
    }
}

struct GeneralDraftView: View {
    @EnvironmentObject private var ads: CloudAds
    @EnvironmentObject private var premium: CloudPremium
    @EnvironmentObject private var network: CloudNetwork
    @EnvironmentObject private var store: LocalReportStore
    @AppStorage("appLanguage") private var appLanguage = "en"
    @State private var exported: URL?
    @State private var exportedReport: GeneralInspectionReport?
    @State private var previewItem: CloudPDFPreviewItem?
    @State private var templateName = ""
    @State var report: GeneralInspectionReport
    @State private var lastPersistedDraft: GeneralInspectionReport?
    @State private var editorInitialized = false
    @State private var pendingRemoval: (() -> Void)?
    @State private var confirmRemoval = false
    var body: some View {
        // Capture the value while the editor's environment is installed, not from an
        // eagerly evaluated NavigationLink destination Binding getter.
        let defaultPDFLayout = store.archive.settings.pdfLayout
        Form {
            Picker("PDF language", selection: $report.pdfLanguage) {
                Text("Default").tag("")
                ForEach(AppLanguage.allCases) { item in Text(item.name).tag(item.rawValue) }
            }
            Picker(CloudPDFWords.paper(appLanguage), selection: Binding(
                get: { report.resolvedPaper.rawValue }, set: { report.pdfPaper = $0 }
            )) {
                ForEach(CloudPDFPaper.allCases) { Text($0.rawValue).tag($0.rawValue) }
            }
            Picker(CloudPDFWords.count(appLanguage), selection: Binding(
                get: { report.resolvedPhotoCount }, set: { report.pdfPhotosPerPage = $0 }
            )) {
                ForEach(CloudPDFOptions.photoCounts, id: \.self) { Text(String($0)).tag($0) }
            }
            TextField(UniversalEditorLabel.title.text(appLanguage), text: Binding(
                get: { report.documentTitle ?? "" },
                set: { report.documentTitle = $0 }
            )).accessibilityIdentifier("report-title-field")
            if report.kind == .freeform || report.kind == .custom {
                Toggle(UniversalEditorLabel.settings.text(appLanguage), isOn: Binding(
                    get: { report.includesSharedSettings },
                    set: { report.useSharedSettings = $0; report.settingsSnapshotCreated = false }
                ))
            }
            if report.includesSharedSettings {
            NavigationLink {
                Form {
                    CloudLayoutFields(language:appLanguage,layout:Binding(
                        get:{report.pdfLayout ?? (report.settingsSnapshotCreated ? nil : defaultPDFLayout) ?? CloudPDFLayout()},
                        set:{report.pdfLayout=$0}
                    ))
                }.navigationTitle(CloudPlacementWords.text(0,appLanguage))
                   .accessibilityIdentifier("report-pdf-layout-options")
            } label: { Text(CloudPlacementWords.text(0,appLanguage)) }
                .accessibilityIdentifier("report-pdf-layout-open")
            Section("Asiakas ja kohde") {
                Picker("Asiakas", selection: $report.customerId) {
                    Text("—").tag("")
                    ForEach(store.archive.customers, id: \.id) { customer in
                        Text(customer.name).tag(customer.id)
                    }
                }
                .onChange(of: report.customerId) { id in
                    report.siteId = ""
                    if let customer = store.archive.customers.first(where: { $0.id == id }) {
                        report.customerName = customer.name
                        report.customerBusinessId = customer.businessId
                        report.customerAddress = customer.address
                        report.customerPostalCode = customer.postalCode
                        report.customerCity = customer.city
                        report.clientOrRepresentative = customer.contactPerson.isEmpty ? customer.name : customer.contactPerson
                        report.clientPhone = customer.phone
                        report.clientEmail = customer.email
                    }
                }
                Picker("Kohde", selection: $report.siteId) {
                    Text("—").tag("")
                    ForEach(store.archive.sites.filter { $0.customerId == report.customerId }, id: \.id) { site in
                        Text(site.name + (site.address.isEmpty ? "" : " – " + site.address)).tag(site.id)
                    }
                }
                .onChange(of: report.siteId) { id in
                    if let site = store.archive.sites.first(where: { $0.id == id }) {
                        report.siteName = site.name
                        report.siteAddress = site.address
                    }
                }
            }
            TextField("Kohde", text: $report.siteAddress)
            TextField("Tilaaja", text: $report.clientOrRepresentative)
            TextField("Kohteen nimi", text: $report.siteName)
            }
            if report.kind != .freeform && report.kind != .custom {
                TextField("Tarkastuksen tarkoitus", text: $report.purposeAndScope, axis: .vertical)
                TextField("Yleiset havainnot", text: $report.generalObservations, axis: .vertical)
            }
            if report.kind == .custom {
                CloudCustomSectionsEditor(sections: Binding(
                    get: { report.customSections ?? [] },
                    set: { report.customSections = $0 }
                ), language: appLanguage)
            }
            if report.kind != .custom || !report.customFields.isEmpty {
            Section(UniversalEditorLabel.fields.text(appLanguage)) {
                TextField(UniversalEditorLabel.fieldHeading.text(appLanguage), text: Binding(
                    get: { report.customFieldsTitle == "OMAT LISÄKENTÄT" ? "" : report.customFieldsTitle },
                    set: { report.customFieldsTitle = $0 }
                ))
                ForEach($report.customFields, id: \.id) { $field in
                    VStack(alignment: .leading) {
                        TextField(UniversalEditorLabel.fieldName.text(appLanguage), text: $field.label)
                        TextField(UniversalEditorLabel.fieldValue.text(appLanguage), text: $field.value, axis: .vertical)
                        Button(UniversalEditorLabel.remove.text(appLanguage), role: .destructive) {
                            let id = field.id
                            pendingRemoval = { report.customFields.removeAll { $0.id == id } }
                            confirmRemoval = true
                        }
                    }
                }
                Button(UniversalEditorLabel.addField.text(appLanguage)) { report.customFields.append(CustomReportField()) }
            }
            }
            CloudPlanEditor(pages: Binding(
                get: { report.planPages ?? [] },
                set: { report.planPages = $0 }
            ), pins: report.numberedPins, language: appLanguage) { id in
                for index in report.observations.indices where report.observations[index].planPin?.pageID == id {
                    report.observations[index].planPin = nil
                }
            }
            if report.kind != .custom || !report.observations.isEmpty {
            ForEach($report.observations, id: \.id) { $observation in
                Section("Kirjaus") {
                    TextField("Tila / sijainti", text: $observation.location)
                    TextField("Kuvaus / tilanne", text: $observation.description, axis: .vertical)
                    TextField("Toimenpiteet / lisätiedot", text: $observation.recommendedAction, axis: .vertical)
                    CloudPlanPinEditor(pages: report.planPages ?? [], pins: report.numberedPins,
                        number: (report.observations.firstIndex(where: { $0.id == observation.id }) ?? 0) + 1,
                        language: appLanguage, pin: $observation.planPin)
                    CloudReportPhotosView(photos: $observation.photos, language: appLanguage)
                    Button(UniversalEditorLabel.remove.text(appLanguage), role: .destructive) {
                        let id = observation.id
                        pendingRemoval = { report.observations.removeAll { $0.id == id } }
                        confirmRemoval = true
                    }
                }
            }
            Button("Lisää kohde") { report.observations.append(InspectionObservation()) }
            }
            if report.kind != .freeform && report.kind != .custom {
                TextField("Yhteenveto", text: $report.summary, axis: .vertical)
            }
            TextField("Tarkastuspäivä", text: $report.inspectionDate)
        }
        .confirmationDialog(UniversalEditorLabel.remove.text(appLanguage) + "?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button(UniversalEditorLabel.remove.text(appLanguage), role: .destructive) {
                pendingRemoval?()
                pendingRemoval = nil
            }
            Button("Cancel", role: .cancel) { pendingRemoval = nil }
        }
        .navigationTitle(report.title(language: appLanguage))
        .toolbar { Button("Tallenna") { applySettings(); _ = store.save(report) } }
        .safeAreaInset(edge: .top) {
            HStack {
                TextField("Mallin nimi", text: $templateName)
                Button("Tallenna malliksi") {
                    applySettings()
                    var template = report
                    template.id = UUID().uuidString.lowercased()
                    template.templateName = templateName.trimmingCharacters(in: .whitespacesAndNewlines)
                    template.planPages = []
                    template.observations = template.observations.map { observation in
                        var clean = observation
                        clean.planPin = nil
                        clean.photos = []
                        return clean
                    }
                    if template.kind == .custom {
                        template.customSections = template.customSections?.map { section in
                            var clean = section
                            clean.fields = section.fields.map { field in
                                var copy = field
                                copy.attachments = []
                                copy.rows = []
                                return copy
                            }
                            return clean
                        }
                    }
                    if store.save(template) { templateName = "" }
                }.disabled(templateName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }.padding().background(.regularMaterial)
        }
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button(CloudPDFWords.preview(appLanguage)) {
                    guard report.customRequiredFieldsFilled else {
                        store.errorMessage = CloudCustomWords.missing(appLanguage)
                        return
                    }
                    applySettings()
                    do { previewItem = CloudPDFPreviewItem(url: try ReportPDF.export(report, preview: true)) }
                    catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
                }
                Button("Luo PDF") {
                    guard report.customRequiredFieldsFilled else {
                        store.errorMessage = CloudCustomWords.missing(appLanguage)
                        return
                    }
                    applySettings()
                    guard store.save(report) else { return }
                    do {
                        exported = try ReportPDF.export(report)
                        exportedReport = report
                        ads.recordExport(premium: premium, network: network)
                    }
                    catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
                }
                if let exported, exportedReport == report { ShareLink(item: exported) { Label("Jaa PDF", systemImage: "square.and.arrow.up") } }
            }.padding().frame(maxWidth: .infinity).background(.regularMaterial)
        }
        .sheet(item: $previewItem) { item in CloudPDFPreview(url: item.url, language: appLanguage) }
        .onAppear {
            guard !editorInitialized else { return }
            if report.kind == .custom {
                if report.customSections == nil {
                    report.customSections = [CloudCustomSection(fields: [CloudCustomField()])]
                }
            } else if report.kind == .freeform {
                if report.customFields.isEmpty { report.customFields.append(CustomReportField()) }
            } else if report.observations.isEmpty {
                report.observations.append(InspectionObservation())
            }
            // Initial placeholder fields are not user edits; do not create an empty report.
            lastPersistedDraft = report
            editorInitialized = true
        }
        .onChange(of: report) { value in
            guard editorInitialized, value != lastPersistedDraft else { return }
            // Persist edits atomically, including those made immediately before going offline.
            // Keep the PDF/settings snapshot behavior of the explicit Save and Export actions.
            if store.save(value, notify: false) { lastPersistedDraft = value }
        }
    }
    private func applySettings() {
        if report.pdfLanguage.isEmpty { report.pdfLanguage = UserDefaults.standard.string(forKey: "defaultPDFLanguage") ?? "en" }
        if report.pdfPaper == nil { report.pdfPaper = report.resolvedPaper.rawValue }
        if report.pdfPhotosPerPage == nil { report.pdfPhotosPerPage = report.resolvedPhotoCount }
        if !report.includesSharedSettings { return }
        guard !report.settingsSnapshotCreated else { return }
        let settings = store.archive.settings
        if report.pdfLayout == nil { report.pdfLayout=settings.pdfLayout }
        report.logoPath = settings.logoPath
        report.headerText = settings.headerText
        report.footerText = settings.footerText
        report.inspectorName = settings.inspectorName
        report.inspectorCertificateNumber = settings.inspectorCertificateNumber
        report.inspectorPhone = settings.inspectorPhone
        report.inspectorEmail = settings.inspectorEmail
        report.signatureImagePath = settings.signatureImagePath
        report.signatureStrokes = settings.signatureStrokes
        report.settingsSnapshotCreated = true
    }
}

private func newDraft(_ template: InspectionReport) -> InspectionReport {
    var report = template
    report.id = UUID().uuidString.lowercased()
    report.templateName = ""
    report.createdAt = ReportDate.today
    report.inspectionDate = ReportDate.today
    report.photos = []
    report.inspectionResult = ""
    report.workStartDate = ""
    report.workEndDate = ""
    return report
}
private func newDraft(_ template: GeneralInspectionReport) -> GeneralInspectionReport {
    var report = template
    report.id = UUID().uuidString.lowercased()
    report.templateName = ""
    report.createdAt = ReportDate.today
    report.inspectionDate = ReportDate.today
    report.planPages = []
    report.customSections = report.customSections?.map { section in
        var clean = section
        clean.fields = section.fields.map { field in
            var copy = field
            copy.attachments = []
            copy.rows = []
            return copy
        }
        return clean
    }
    report.observations = report.observations.map { observation in
        var copy = observation
        copy.id = UUID().uuidString.lowercased()
        copy.photos = []
        copy.planPin = nil
        return copy
    }
    return report
}

// The Android Cloud palette is the light theme reference. Use semantic
// surfaces in dark mode rather than forcing those light colors.
private enum CloudHomePalette {
    static func accent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.56, green: 0.76, blue: 1) : rgb(0x1E5B91)
    }
    static func canvas(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(uiColor: .systemBackground) : rgb(0xF0F7FF)
    }
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(uiColor: .secondarySystemBackground) : .white
    }
    static func border(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(uiColor: .separator) : rgb(0xD3E1EF)
    }
    static func header(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(uiColor: .secondarySystemBackground) : rgb(0xDEEEFF)
    }
    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .primary : rgb(0x1C302C)
    }
    private static func rgb(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255,
              green: Double((hex >> 8) & 255) / 255,
              blue: Double(hex & 255) / 255)
    }
}

private struct CloudHomeLabelStyle: LabelStyle {
    @Environment(\.colorScheme) private var colorScheme
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.icon
                .foregroundStyle(CloudHomePalette.accent(colorScheme))
                .accessibilityHidden(true)
            configuration.title.padding(.vertical, 10)
        }
    }
}

private struct CloudHomeCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.75 : 1)
    }
}

private extension UniversalReportType {
    var homeSymbol: String {
        switch self {
        case .inspection: "doc.text.magnifyingglass"
        case .defects: "exclamationmark.triangle"
        case .handover: "checkmark.seal"
        case .warranty: "shield"
        case .visit: "mappin"
        case .supervision: "checklist"
        case .custom: "doc.badge.plus"
        case .freeform: "square.and.pencil"
        }
    }
}
