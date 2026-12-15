import SwiftUI
import GoogleSignIn
import UIKit

// The Google session authorizes Drive only. No Tarkastus user account is created.
struct CloudDriveView: View {
    @EnvironmentObject private var premium: CloudPremium
    private let scope = "https://www.googleapis.com/auth/drive"
    @AppStorage("cloudPDFCompanyBindingV1") private var binding = Data()
    @State private var email = ""
    @State private var folderInput = ""
    @State private var selectedFolder: DriveClient.SharedFolder?
    @State private var folders: [DriveItem] = []
    @State private var busy = false
    @State private var notice = ""
    @State private var confirmSync = false

    private struct CompanyBinding: Codable, Equatable {
        let identity: String
        let folder: String
        let name: String
    }
    private var bound: CompanyBinding? {
        try? JSONDecoder().decode(CompanyBinding.self, from: binding)
    }
    private var connected: Bool { !email.isEmpty }
    var body: some View {
        Form {
#if DEBUG
            if premium.canUseDrive {
            Section("Google Drive") {
                if connected { Text(email) }
                Button("Connect Google Drive") { connect() }
                Button("Disconnect", role: .destructive) {
                    GIDSignIn.sharedInstance.signOut()
                    email = ""
                    selectedFolder = nil
                    folders = []
                    folderInput = bound?.folder ?? ""
                    notice = ""
                }.disabled(!connected)
            }
            Section("Shared folder access") {
                Text("The folder owner invites colleagues through Google Drive. Each employee selects the shared folder in Tarkastus Cloud.")
                Link(AppMessage.text("Open Google Drive"), destination: URL(string: "https://drive.google.com/drive/my-drive")!)
            }
            Section("Company folder") {
                if let bound {
                    Text(bound.name).font(.headline)
                    Text("Local archive is linked to a company folder. Disconnecting does not remove this protection.").font(.caption)
                }
                TextField("Folder ID", text: $folderInput)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .disabled(bound != nil)
                    .onChange(of: folderInput) { _ in selectedFolder = nil }
                Button("Check folder") { checkFolder() }
                    .disabled(!connected || folderInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                Button("List root folders") { loadFolders() }
                    .disabled(!connected || bound != nil)
                ForEach(folders, id: \.id) { folder in
                    Button { folderInput = folder.id; selectedFolder = nil } label: {
                        HStack {
                            Text(folder.name)
                            Spacer()
                            if folderInput == folder.id { Image(systemName: "checkmark") }
                        }
                    }.disabled(bound != nil)
                }
                if let selectedFolder { Text(selectedFolder.name).font(.headline) }
                Button("Synchronize") { confirmSync = true }
                    .disabled(!connected || selectedFolder == nil)
                Text("Existing shared reports are not overwritten yet.").font(.caption)
            }
            if busy { ProgressView() }
            if !notice.isEmpty { Text(notice) }
            } else {
                NavigationLink { CloudPremiumView() } label: { Label { Text(verbatim: "Premium") } icon: { Image(systemName: "crown") } }
            }
#else
            Section("Google Drive") {
                Link(AppMessage.text("Open Google Drive"), destination: URL(string: "https://drive.google.com/drive/my-drive")!)
            }
#endif
        }
        .navigationTitle("Google Drive")
        .disabled(busy)
#if DEBUG
        .task {
            guard premium.canUseDrive else { return }
            folderInput = bound?.folder ?? ""
            if let current = GIDSignIn.sharedInstance.currentUser {
                email = current.profile?.email ?? ""
            } else if GIDSignIn.sharedInstance.hasPreviousSignIn() {
                busy = true
                defer { busy = false }
                do {
                    let user = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
                    email = user.profile?.email ?? ""
                } catch { notice = AppMessage.error(error, fallback: "Connect Google Drive first.") }
            }
        }
        .confirmationDialog("Synchronize", isPresented: $confirmSync, titleVisibility: .visible) {
            Button("Synchronize") { synchronize() }
            Button("Cancel", role: .cancel) {}
        } message: { Text(selectedFolder?.name ?? "") }
#endif
    }

    private func connect() {
        guard let controller = presenter() else {
            notice = AppMessage.text("Google OAuth configuration is missing.")
            return
        }
        run {
            let result = try await GIDSignIn.sharedInstance.signIn(
                withPresenting: controller, hint: nil, additionalScopes: [scope])
            email = result.user.profile?.email ?? ""
            selectedFolder = nil
            folders = []
            folderInput = bound?.folder ?? ""
            guard result.user.grantedScopes?.contains(scope) == true else {
                throw DriveError.invalidResponse
            }
            notice = AppMessage.text("Google account connected.")
        }
    }

    private func presenter() -> UIViewController? {
        let window = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap { $0.windows }.first(where: { $0.isKeyWindow })
        var controller = window?.rootViewController
        while let next = controller?.presentedViewController { controller = next }
        return controller
    }

    private func client() async throws -> (DriveClient, String) {
        guard premium.canUseDrive,
              let user = GIDSignIn.sharedInstance.currentUser,
              user.grantedScopes?.contains(scope) == true else {
            throw DriveError.invalidResponse
        }
        let refreshed = try await user.refreshTokensIfNeeded()
        guard let identity = refreshed.userID, !identity.isEmpty else { throw DriveError.invalidResponse }
        if !binding.isEmpty {
            guard let bound, bound.identity == identity else {
                throw NSError(domain: "PrivateBackup", code: 2, userInfo: [
                    NSLocalizedDescriptionKey: "This local archive is bound to another Google account or company folder. Synchronization blocked."
                ])
            }
        }
        return (DriveClient(accessToken: refreshed.accessToken.tokenString), identity)
    }

    private func checkFolder() {
        run {
            let (client, _) = try await client()
            let id = try folderID(from: folderInput)
            let folder = try await client.writableCompanyFolder(id)
            if let bound, bound.folder != folder.id { throw DriveError.invalidName }
            selectedFolder = folder
            notice = AppMessage.text("Folder is readable.")
        }
    }

    private func loadFolders() {
        run {
            let (client, _) = try await client()
            let own = try await client.children(of: "root")
            let shared = try await client.sharedFolders()
            var seen = Set<String>()
            folders = (own + shared).filter {
                $0.mimeType == "application/vnd.google-apps.folder" && seen.insert($0.id).inserted
            }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        }
    }

    private func synchronize() {
        guard let selectedFolder else { return }
        run {
            let (client, identity) = try await client()
            let folder = try await client.writableCompanyFolder(selectedFolder.id)
            if let bound {
                guard bound.identity == identity, bound.folder == folder.id else { throw DriveError.invalidName }
            } else {
                guard binding.isEmpty else { throw DriveError.invalidResponse }
                // Persist before the first transfer; a failed/partial sync must not allow cross-company upload.
                binding = try JSONEncoder().encode(CompanyBinding(identity: identity, folder: folder.id, name: folder.name))
            }
            guard premium.canUseDrive else { throw DriveError.invalidResponse }
            notice = try await PDFSync.sync(client: client, company: folder.id, account: identity)
        }
    }

    private func folderID(from raw: String) throws -> String {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        var id = text
        if let url = URL(string: text), url.scheme == "https", url.host == "drive.google.com" {
            let parts = url.pathComponents
            if let index = parts.firstIndex(of: "folders"), parts.indices.contains(index + 1) {
                id = parts[index + 1]
            } else {
                id = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                    .queryItems?.first(where: { $0.name == "id" })?.value ?? ""
            }
        }
        guard id.range(of: "^[A-Za-z0-9_-]+$", options: .regularExpression) != nil,
              id != "root" else { throw DriveError.invalidName }
        return id
    }

    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy, premium.canUseDrive else { return }
        busy = true
        notice = ""
        Task { @MainActor in
            defer { busy = false }
            do { try await action() }
            catch { notice = AppMessage.error(error, fallback: "Cloud operation failed. Check your connection and try again.") }
        }
    }
}
