# iPhone and iPad testing

The universal Cloud build no longer uses a Tarkastus account, Firebase, or the old account-linked Google login. Local reports and backups are preserved. The Google Drive link is temporary; the PDF-only shared-folder integration is a separate task.

## Build and test

- On macOS, install Xcode and XcodeGen, run `bash scripts/fetch_android_icon.sh`, then `xcodegen generate`.
- Open TarkastusCloud.xcodeproj and build the TarkastusCloud scheme.
- Simulator CI checks localization, template and PDF models, and compiles the app.
- For physical devices, select your Apple development team in Xcode and configure signing. The unsigned IPA workflow is not an App Store or TestFlight release.
- Verify first launch language selection, subsequent welcome screen, biometric protection, report editors, PDF generation, photo and plan editing, and local backups.
- Check that reinstall/restore works before any release.
- Do not use the removed Firebase setup script or embed GoogleService-Info.plist. A standalone Drive integration will require its own configuration and tests.

The minimum supported OS is iOS 16.0. No backend account migration or deletion of previously created Firebase accounts is performed by this source-code change.

## Shared PDF exchange (implementation stage)

The PDF exchange engine now targets the same top-level `TarkastusCloud_PDF` folder inside the company-selected Drive folder as the current Android release branch. It preserves the relative subfolder structure and exchanges finished PDFs only. It does not publish report JSON, photos, templates, or personal backups.

- A PDF present on only one side is copied to the other.
- Equal SHA-256 contents are left alone.
- Different PDFs with the same relative path remain untouched on their respective sides; a conflict is counted. No automatic overwrite, deletion, or conflict resolution.
- Invalid PDF headers, duplicate Drive names, unsafe path components, and failed content verification are rejected. Pending Android uploads are ignored.
- No legacy folder is automatically migrated or deleted.

The new engine is not yet exposed in the settings UI. Before enabling it, add standalone Google Drive authorization (without Firebase or a Tarkastus account), explicit account/company-folder binding, a conflict review flow, and Premium entitlement checks. Personal backups must remain separate from the shared company folder. Validate the OAuth configuration and two-way exchange on real iOS and Android devices, including reinstall and a shared folder containing existing PDFs. The current regression test exercises the exchange policy; it is not an end-to-end Google Drive test.
