# iPhone and iPad testing

The universal Cloud build no longer uses a Tarkastus account, Firebase, or the old account-linked Google login. Local reports and backups are preserved. The Debug build now includes a standalone Google Drive connection for PDF-only sharing. The Release build keeps this connection disabled until production entitlement and OAuth review are complete.

## Build and test

- On macOS, install Xcode and XcodeGen, run `bash scripts/fetch_android_icon.sh`, then `xcodegen generate`.
- Open TarkastusCloud.xcodeproj and build the TarkastusCloud scheme.
- Simulator CI checks localization, template and PDF models, and compiles the app.
- For physical devices, select your Apple development team in Xcode and configure signing. The unsigned IPA workflow is not an App Store or TestFlight release.
- Verify first launch language selection, subsequent welcome screen, biometric protection, report editors, PDF generation, photo and plan editing, and local backups.
- Check that reinstall/restore works before any release.
- Do not use the removed Firebase setup script or embed GoogleService-Info.plist. The standalone Google OAuth client ID and redirect scheme are generated from project.yml. No Firebase configuration or Google client secret is needed.

The minimum supported OS is iOS 16.0. No backend account migration or deletion of previously created Firebase accounts is performed by this source-code change.

## Shared PDF exchange (implementation stage)

The PDF exchange engine now targets the same top-level `TarkastusCloud_PDF` folder inside the company-selected Drive folder as the current Android release branch. It preserves the relative subfolder structure and exchanges finished PDFs only. It does not publish report JSON, photos, templates, or personal backups.

- A PDF present on only one side is copied to the other.
- Equal SHA-256 contents are left alone.
- Different PDFs with the same relative path remain untouched on their respective sides; a conflict is counted. No automatic overwrite, deletion, or conflict resolution.
- Invalid PDF headers, duplicate Drive names, unsafe path components, and failed content verification are rejected. Pending Android uploads are ignored.
- No legacy folder is automatically migrated or deleted.

In Debug, open Settings → Backup and synchronization → Google Drive:
1. Connect the Google account. This is Drive authorization only.
2. List folders (includes My Drive root folders and directly shared folders), or enter a folder ID or Google Drive folder link.
3. Check folder. The selected folder must be a non-root folder with permission to add children.
4. Confirm Synchronize. Before the first transfer, the archive is bound to the Google identity and selected company folder. Disconnecting does not remove this binding. No report metadata or personal backups are synchronized.
5. Check the upload/download/conflict counts. A same-name PDF with different contents remains intact on both devices.

The configured iOS OAuth client is the previously used client for bundle ID fi.vladi.tarkastuscloud. Confirm it remains active in Google Cloud, enable the Drive API, and configure OAuth consent/test users. This prototype requests the restricted full Drive scope because it must enumerate and exchange existing PDFs inside a user-selected shared folder. Before production, evaluate a narrower Google Picker/drive.file approach; if restricted scope remains necessary, complete applicable Google verification and policy requirements. See https://developers.google.com/workspace/drive/api/guides/api-specific-auth.

The feature remains Debug-only, not an unrestricted Free feature. Before production, implement StoreKit Premium entitlement, a conflict review flow, account/folder migration with isolation of old data, and private Drive backups with separate folder validation. Existing local backups are unchanged. Validate the OAuth configuration and two-way exchange on real iOS and Android devices, including reinstall and a shared folder containing existing PDFs. The current regression test exercises the exchange policy; it is not an end-to-end Google Drive test.
