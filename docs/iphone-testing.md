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
