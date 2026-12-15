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

Cloud does not offer collaborative editing, shared editable reports, shared templates, or shared customer directories. Each user edits and stores their own reports locally. Only completed PDF files are exchanged through the selected shared Google Drive folder. Private backups remain separate. Use the same PDF-only wording in App Store Connect and product marketing.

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

The feature remains Debug-only and now requires Premium entitlement (or the explicit Debug test override). Before production, complete OAuth review, conflict review, account/folder migration with isolation of old data, offline Free restrictions and ad integration. Existing local backups are unchanged. Validate the OAuth configuration and two-way exchange on real iOS and Android devices, including reinstall and a shared folder containing existing PDFs. The current regression test exercises the exchange policy; it is not an end-to-end Google Drive test.

## Private Drive backups and StoreKit 2

In the Debug build, Settings → Free/Premium lets testers enable or disable Test Premium. It defaults to enabled in Debug; the override is not compiled into Release. Google Drive operations are gated by this entitlement. The app reads verified StoreKit transactions, observes transaction updates, refreshes on foreground entry, and supports purchase restoration and Apple's subscription management page. Release purchases and Drive access are intentionally disabled until the production feature set and OAuth review are complete.

Create an auto-renewable monthly subscription in App Store Connect with product ID `fi.vladi.tarkastuscloud.premium.monthly` (proposed identifier; must match App Store Connect). Set the desired Finnish price near EUR 2.99/month and configure a one-week introductory free trial for eligible subscribers. Pricing is read from StoreKit; no hardcoded payment or trial promise is made. Test purchase, cancellation, expiration, grace period, interrupted purchase, restoration after reinstall, and revoked entitlement with StoreKit sandbox. No Tarkastus login or Firebase is required.

In Google Drive settings, create a private backup, list backups, then restore a selected backup only after confirmation. The app uses the dedicated My Drive root-level folder `TarkastusCloud_Private_iOS`, checks that the folder and non-root ancestors are owned by the connected user and not shared, and excludes the selected/bound company folder and its descendants. Individual backup files are checked for private ownership and parent folder. The JSON envelope contains the local archive backup, Google identity, company binding, and SHA-256 payload checksum. It is not application-level encrypted. It contains report data, settings, images and PDFs, so never share the folder. The format is iOS-specific; Android compatibility is not claimed.

After reinstall: connect the same Google account, enable sandbox/test Premium, list private backups and restore on a fresh device. Company binding is restored before importing a bound backup, so an archive from another company cannot be silently merged. Restoration retains a local recovery copy using the existing backup mechanism. A real device round trip, conflict tests and OAuth configuration validation remain mandatory before distribution.

## Free connectivity and advertising (Debug)

The main screen has a crown (outlined for Free, gold filled for Premium) opening subscription settings. Turn off Test Premium to exercise Free. NWPathMonitor watches network availability; the main navigation tree stays alive behind a blocking screen when there is no network path, preserving an in-memory draft. Reconnect to resume. Premium remains usable offline. NWPathMonitor reports available network paths, not guaranteed external internet reachability; captive portals, presented sheets, and unsaved draft recovery after process termination need device testing.

The Debug app uses Google's sample AdMob app and unit IDs only, via Swift Package Manager. UMP consent is requested before ad requests; consent failure suppresses ads. The main screen shows a fixed banner for online Free users, and successful final PDF exports (not previews or errors) increment a persistent counter. At 20 exports an interstitial may appear when returning to the main page if a preloaded ad is available. If no ad is ready, the document workflow is not delayed. Premium users neither request nor display these ads. Advertising privacy options are available when required by UMP. Release ad requests remain disabled; configure iOS-specific production IDs, consent messages, SKAdNetwork identifiers, privacy disclosures and applicable ATT behavior before enabling production ads. See https://developers.google.com/admob/ios/quick-start and https://developers.google.com/admob/ios/privacy.

Check on iPhone/iPad: initial network check, airplane mode during editing and with sheets open, restored network, Free/Premium transitions, consent accepted/declined/error, banner layout, exactly 20 completed exports, failed exports and previews not counted, and no ads in Premium. 

## Localization expansion to 25 languages

All 25 planned languages are now active in the interface and independent PDF language selection: English, Finnish, Swedish, Norwegian Bokmål, Danish, Estonian, Latvian, Lithuanian, Russian, German, French, Spanish, Italian, Polish, Dutch, Portuguese, Czech, Slovak, Hungarian, Romanian, Bulgarian, Croatian, Slovenian, Greek and Ukrainian.

All 16 additional locale drafts under `localization/staged` contain 249 interface keys and 72 standard PDF captions each, with no missing entries. The app packages the reviewed candidate strings, and dynamic dictionaries for report types, custom fields, PDF settings, plans, photos, templates, greetings, Premium, network and advertising cover the same locale set. User-entered content is preserved in its original language.

CI runs `python3 scripts/check_localization.py` and `python3 scripts/check_staged_localization.py --require-complete` to validate coverage and placeholder consistency. These are structural checks, not a guarantee of linguistic or visual quality. Native iPhone/iPad and PDF rendering checks remain necessary, including Greek and Cyrillic text, long labels, and switching interface and PDF languages independently. Some base keys are legacy and should be audited before release.

## Stabilization and device validation

- Shared PDF uploads are staged under `tarkastus-pending-` names and verified by SHA-256 before publication. Simultaneous uploads can still create duplicate names because Drive does not enforce unique sibling names; synchronization rejects ambiguous names and never overwrites a different PDF. Interrupted staging objects are ignored.
- Local PDF exports preserve earlier files using numeric suffixes only when the normal name already exists. Preview uses an isolated temporary directory. Tests cover filename sanitization, Unicode length and collision preservation.
- Private restore checks all destination conflicts before writing and rolls back newly added files if committing the archive fails. A recovery copy remains available. A device crash during restoration and large backup memory use still require testing.
- Interstitial eligibility is read from the persisted successful export counter. Ads are only requested by online Free users in Debug after consent; test the transition back from an editor, consent rejection, app restart and Premium changes on actual devices.
- CI includes Foundation-only regression tests for shared PDF policy and backup restore. CI supersedes stale PR builds while keeping manually requested device builds independent.

Before release, verify eight report types, all attachment and PDF layouts, the 25 interface and PDF locales, biometry, Android/iOS shared PDF round trips, Google account isolation and private restore on a clean device. StoreKit purchases, trial and price must be configured and tested in App Store Connect. Production Drive and ad requests remain disabled; enable only after OAuth, AdMob consent/privacy and Apple signing/configuration review.
