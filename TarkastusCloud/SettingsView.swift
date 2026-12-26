import SwiftUI
import UIKit
import PhotosUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: LocalReportStore
    @EnvironmentObject private var premium: CloudPremium
    @EnvironmentObject private var network: CloudNetwork
    @EnvironmentObject private var ads: CloudAds
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appLanguage") private var appLanguage = "en"
    var body: some View {
        Form {
            NavigationLink { CloudPDFSettingsView(language: appLanguage) } label: { Text(CloudPDFWords.settings(appLanguage)) }
                .accessibilityIdentifier("settings-pdf")
            NavigationLink { CloudPremiumView() } label: {
                Label(premium.hasPremium ? "Premium" : "Free", systemImage: premium.hasPremium ? "crown.fill" : "crown")
                    .foregroundStyle(premium.hasPremium ? Color.orange : Color.secondary)
            }
            if CloudAds.allowed(premium, network) && ads.privacyRequired {
                Button(CloudAdsPrivacyWords.label(appLanguage)) {
                    Task { await ads.privacyOptions(premium: premium, network: network) }
                }
            }
            NavigationLink { CloudUserGuide(language: appLanguage) } label: { Label(CloudUserGuide.title(appLanguage), systemImage: "book") }
            Section("Language") {
                LanguageSettingsPicker()
            }
            Section("Security") {
                CloudBiometricSetting()
                Text("Protect access with Face ID or Touch ID.").font(.caption)
            }
            NavigationLink("General settings") { GeneralSettingsView(settings: store.archive.settings) }
                .accessibilityIdentifier("settings-general")
            NavigationLink("Private backup") { CloudLocalBackupView() }
                .accessibilityIdentifier("settings-local-backup")
            NavigationLink("Google Drive") { CloudDriveView() }
                .accessibilityIdentifier("settings-google-drive")
            Button("Back") { dismiss() }
            if let website = URL(string: "https://vladi.fi/") {
                Link(destination: website) {
                    Text(verbatim: "VLADI Mobile Tools & Vision · vladi.fi")
                        .font(.footnote)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .accessibilityIdentifier("settings-developer-website")
            }
        }
        .navigationTitle("Settings and synchronization")
    }
}

struct CloudLocalBackupView: View {
    @EnvironmentObject private var store: LocalReportStore
    @EnvironmentObject private var premium: CloudPremium
    @AppStorage("appLanguage") private var appLanguage = "en"
    @State private var importingBackup = false
    @State private var confirmRestore = false
    @State private var pendingBackup: PrivateBackup?
    @State private var backupURL: URL?
    @State private var backupError = ""
    @State private var backupScope: CloudBackupScope = .all
    @State private var pendingRevision: UInt64?
    private var backupAllowed: Bool { premium.canUseLocalBackups && store.isAvailable }
    var body: some View {
        Form {
            Section("Private backup") {
                if premium.canUseLocalBackups {
                    CloudBackupScopePicker(archive: store.archive, selection: $backupScope, language: appLanguage)
                    if backupScope != .all { Text(CloudGroupWords.text(.scopedNote, appLanguage)).font(.caption) }
                    Button("Create backup") {
                        guard backupAllowed else { return }
                        do { backupURL = try PrivateBackup.create(store: store, scope: backupScope); backupError = "" }
                        catch { backupError = CloudGroupWords.backupError(error, language: appLanguage) }
                    }.disabled(!backupAllowed).accessibilityIdentifier("local-backup-create")
                    Button("Restore backup") { if backupAllowed { importingBackup = true } }.disabled(!backupAllowed).accessibilityIdentifier("local-backup-restore")
                    if let backupURL, backupAllowed { ShareLink(item: backupURL) { Text(CloudGroupWords.text(.saveFiles, appLanguage)) } }
                    Text("Contains personal settings and reports. Do not save in the shared company folder.").font(.caption)
                    if !backupError.isEmpty { Text(backupError) }
                } else {
                    NavigationLink { CloudPremiumView() } label: { Text(verbatim: "Premium") }
                        .accessibilityIdentifier("local-backup-premium")
                }
            }
        }
        .fileImporter(isPresented: $importingBackup, allowedContentTypes: [.json]) { result in
            guard backupAllowed else { pendingBackup = nil; return }
            do { pendingBackup = try PrivateBackup.read(result.get()); pendingRevision = store.revision; confirmRestore = true }
            catch { backupError = CloudGroupWords.backupError(error, language: appLanguage) }
        }
        .confirmationDialog(pendingBackup?.isScoped == true ? CloudGroupWords.text(.importGroup, appLanguage) : AppMessage.text("Replace local archive?"), isPresented: $confirmRestore, titleVisibility: .visible) {
            Button(pendingBackup?.isScoped == true ? CloudGroupWords.text(.add, appLanguage) : AppMessage.text("Restore"),
                   role: pendingBackup?.isScoped == true ? nil : .destructive) {
                guard backupAllowed else { pendingBackup = nil; return }
                do {
                    if let pendingBackup {
                        guard pendingRevision == store.revision else { throw NSError(domain: "PrivateBackup", code: 11, userInfo: nil) }
                        backupURL = try pendingBackup.restore(store: store)
                        backupError = ""
                    }
                } catch { backupError = CloudGroupWords.backupError(error, language: appLanguage) }
                pendingBackup = nil
            }
            Button("Cancel", role: .cancel) { pendingBackup = nil }
        } message: {
            if pendingBackup?.isScoped == true { Text(CloudGroupWords.text(.scopedNote, appLanguage)) }
            else { Text("A recovery copy of your current archive will be saved first.") }
        }
        .onChange(of: premium.canUseLocalBackups) { allowed in
            if !allowed { pendingBackup = nil; pendingRevision = nil; confirmRestore = false; importingBackup = false; backupURL = nil }
        }
        .navigationTitle("Private backup")
    }
}

struct GeneralSettingsView: View {
    @EnvironmentObject private var store: LocalReportStore
    @Environment(\.dismiss) private var dismiss
    @State var settings: AppSettings
    @State private var logo: PhotosPickerItem?
    @State private var signature: PhotosPickerItem?
    @State private var drawingSignature = false
    var body: some View {
        Form {
            Section("Yritys") {
                PhotosPicker(selection: $logo, matching: .images) { Text("Valitse logo") }
                if let image = PhotoFiles.image(settings.logoPath) {
                    Image(uiImage: image).resizable().scaledToFit().frame(height: 80)
                    Button("Poista logo", role: .destructive) { settings.logoPath = "" }
                }
                TextField("Ylätunniste", text: $settings.headerText, axis: .vertical)
                TextField("Alatunniste", text: $settings.footerText, axis: .vertical)
            }
            Section("Tarkastaja") {
                TextField("Nimi", text: $settings.inspectorName)
                TextField("Sertifikaatti", text: $settings.inspectorCertificateNumber)
                TextField("Puhelin", text: $settings.inspectorPhone)
                TextField("Sähköposti", text: $settings.inspectorEmail)
                Button("Draw signature") { drawingSignature = true }
                PhotosPicker(selection: $signature, matching: .images) { Text("Valitse allekirjoitus") }
                if let image = PhotoFiles.image(settings.signatureImagePath) {
                    Image(uiImage: image).resizable().scaledToFit().frame(height: 80)
                    Button("Poista allekirjoitus", role: .destructive) { settings.signatureImagePath = "" }
                }
            }
            Section("Inspector profiles") {
                ForEach(settings.inspectorProfiles ?? [], id: \.id) { profile in
                    Button(profile.name) {
                        settings.inspectorName = profile.name
                        settings.inspectorCertificateNumber = profile.certificateNumber
                        settings.inspectorPhone = profile.phone
                        settings.inspectorEmail = profile.email
                        settings.signatureImagePath = profile.signatureImagePath
                        settings.signatureStrokes = profile.signatureStrokes
                    }
                }.onDelete { offsets in
                    var profiles = settings.inspectorProfiles ?? []
                    profiles.remove(atOffsets: offsets)
                    settings.inspectorProfiles = profiles
                }
                Button("Save current inspector as profile") {
                    var profiles = settings.inspectorProfiles ?? []
                    let profile = InspectorProfile(name: settings.inspectorName, certificateNumber: settings.inspectorCertificateNumber, phone: settings.inspectorPhone, email: settings.inspectorEmail, signatureStrokes: settings.signatureStrokes, signatureImagePath: settings.signatureImagePath)
                    profiles.append(profile)
                    settings.inspectorProfiles = profiles
                }.disabled(settings.inspectorName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                 .accessibilityIdentifier("inspector-save-profile")
            }
            NavigationLink("Asiakkaat ja kohteet") { CustomerDirectoryView() }

            Button("Tallenna") { if store.saveSettings(settings) { dismiss() } }
        }
        .navigationTitle("General settings")
        .sheet(isPresented: $drawingSignature) {
            SignatureDrawingView { data in
                do { settings.signatureImagePath = try PhotoFiles.saveSignature(data) }
                catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
            }
        }
        .onChange(of: logo) { item in
            Task { @MainActor in
                do { if let data = try await item?.loadTransferable(type: Data.self) { settings.logoPath = try PhotoFiles.save(data) } }
                catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
            }
        }
        .onChange(of: signature) { item in
            Task { @MainActor in
                do { if let data = try await item?.loadTransferable(type: Data.self) { settings.signatureImagePath = try PhotoFiles.saveSignature(data) } }
                catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
            }
        }
    }
}
