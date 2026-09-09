# Step 27 privacy audit

Date: September 7, 2026. Website implementation step 3; public copy is step 4.
The owner approved the audit, and the account-side answer was published on
September 9, 2026 after the public links and app integration were verified.

Source baseline: ChessNotationFluency `4f7f178`, SwiftChessTools `24c66f6`.
The audit added the application privacy manifest described below. It did not
upload a build; the later approved website-integration pass published the
policy URL and App Store Connect response.

## Conclusion and App Store answers

Published answer: **No, we do not collect data from this app.** No tracking, no
tracking domains, and no collected-data categories are declared in the manifest.
This is an assessment of the reviewed implementation under Apple's App Store
definition of collection, not a claim that the app stores no personal data.

Practice and imported-game data stay in app-managed local storage or the user's
private iCloud document storage. There is no developer backend, public/shared
CloudKit database, custom purchase server, analytics SDK, advertising SDK,
telemetry endpoint, or developer-controlled upload path in the reviewed code.
Apple's iCloud and StoreKit services handle synchronization and purchases.

Apple defines collection in terms of transmission that permits developer or
third-party-partner access beyond servicing a request. Its guidance excludes
on-device processing and says developers are not responsible for disclosing
Apple's own collection. These rules support the proposed answer for the
reviewed private storage and on-device entitlement handling.

Do not add Gameplay Content, User ID, Purchase History, or Product Interaction
merely because the app stores or reads those values locally. Reassess the label
if developer-accessible uploads or SDKs are introduced. Apple-provided optional
diagnostics and TestFlight feedback may still reach the developer through
Apple's services; do not promise that the developer can never receive a crash
report or information voluntarily supplied by a user.

## Data inventory

| Data | Purpose and destination | Source evidence |
| --- | --- | --- |
| Practice choices and last selected game | Local app-only UserDefaults; current practice configuration also belongs to the profile | `ChessNotationFluencyApp/RememberedPracticeStore.swift`; `ChessNotationFluencyCore/FluencyProfile.swift` |
| Exercise history | Game/checkpoint IDs, first submitted answer, canonical answer, attempts, outcomes, error categories, response duration, completion time, and practice configuration; app-private profile | `ChessNotationFluencyCore/FluencyProfile.swift` |
| Recent sessions and profile metadata | Session timestamps/counts, random profile/session identifiers, schema and history generation; same private profile | `ChessNotationFluencyCore/FluencyProfile.swift` |
| Imported PGN | Normalized PGN including preserved source tags, player names/ratings, event/site/date, moves, and derived training metadata; one private JSON document per game | `ChessNotationFluencyCore/ImportedGameLibrary.swift`; `ImportedGameDocumentStore.swift` |
| Import draft and chosen file | User-entered/pasted text or explicitly chosen file, read through security-scoped access; selection fills editor, explicit Import persists | `ChessNotationFluencyApp/FluencyPrototypeModel.swift` (`loadPGNText`, import); `SupportingPreviewViews.swift` |
| Purchase entitlement | StoreKit product and verified transactions used on device to grant or revoke access; Apple processes payment; no app-owned transaction upload or card collection | `ChessNotationFluencyApp/FullGameLibraryStore.swift` |
| Bundled catalog and artwork | Shipped local resources; source URLs are metadata, not automatically fetched | `ChessNotationFluencyCore/TrainingCatalog.swift`; `SwiftChessTools/Package.swift` |
| External acknowledgements links | User-initiated browser links to Lichess and Creative Commons; those sites receive normal browser requests | `ChessNotationFluencyApp/SummaryAndSettingsViews.swift` |

The normalized personal PGN can retain more identifying source tags than the
Game Info screen displays. Anonymization of the bundled catalog does not apply
to imported personal games. Content-derived imported-game hashes and profile
UUIDs are internal document identifiers, not device fingerprints.

## Storage, synchronization, and deletion

- `FluencyProfileRuntime.swift` selects private Application Support storage or
  the `Data` directory of `iCloud.com.trickfest.ChessNotationFluency`.
- This uses **iCloud documents (`CloudDocuments`)**, not app-managed CloudKit
  record databases. Avoid describing a CloudKit public database or developer
  access to private records in the public policy.
- The profile is `FluencyProfileDocumentStore.profileFileName`; imported games
  reside separately under `ImportedGames`. Both stores coordinate file access.
- iCloud unavailability, local continuity, and later promotion can leave local
  and downloaded copies. Disabling iCloud does not automatically erase them.
- Reset Statistics clears the active profile's exercise history and recent
  sessions while keeping its identity and practice configuration. Imported
  games and the Apple purchase entitlement are retained.
- Imported-game deletion removes the selected private game document; it does
  not rewrite previous exercise history or the original user-selected PGN file.
- Synchronization is eventual. An offline device or retained local copy may
  later restore older data under the accepted conflict policy. Do not promise
  instant deletion from all devices, Apple backups, or retained file versions.
- Uninstalling the app is not a guarantee of deleting iCloud data. The policy
  should explain app controls and Apple storage controls without implying that
  the developer can remotely erase the user's private iCloud storage.

## Required-reason API review

One missing declaration was identified and corrected:

| Category | Reason | Usage and owning bundle |
| --- | --- | --- |
| `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1` | `RememberedPracticeStore` reads/writes its own preferences using `UserDefaults.standard`; declared in the main app's `PrivacyInfo.xcprivacy` |

The app's synchronized Xcode source folder includes the manifest in the main
application resource bundle. The same declaration ships on iPhone/iPad and Mac.

No direct use of the other listed categories was found in shipping sources:
file timestamps, system boot time, disk capacity, or active keyboard enumeration.
Specifically, `TrainingCatalog` reads `URLResourceValues.fileSize` via
`.fileSizeKey` to validate its bundled archive. Neither is on Apple's current
required-reason API list; do not add a file-timestamp declaration solely because
the C617.1 reason text mentions file size. Profile `Date` values are app-recorded
events, not filesystem timestamps. Hardware keyboard detection through
GameController is not `UITextInputMode.activeInputModes`.

The linked SwiftChessTools products are ChessCore and ChessUI; ChessUI depends
only on ChessCore and bundles local piece artwork. The package has no external
package dependencies. No required-reason API calls, collection, tracking, or
network requests were found in those modules. No dependency modification was
needed. ChessUCI and development-only curator tools are outside the shipped
dependency graph. Binary import inspection supplements the source audit; it
does not replace Apple's eventual distribution validation.

## Public-policy inputs for the next step

- Developer/contact: Mark Harris, `trickfest@gmail.com`.
- Privacy URL: `https://www.marktharris.com/apps/chess-notation-fluency/privacy/`.
- Support URL: `https://www.marktharris.com/apps/chess-notation-fluency/support/`.
- Explain private local/iCloud data, imported metadata, Apple's purchases, and
  the deletion limitations above in plain language.
- Support emails may contain the sender's address, message, and voluntarily
  attached files. Describe their use for responding to requests. Do not invent
  a retention period or imply that emails never reach the developer.
- The planned Azure static site has no analytics, forms, external scripts, or
  app-data upload service. Hosting providers may process ordinary request
  metadata; verify deployed behavior before publishing definitive claims.
- The existing in-app Privacy text describes the profile but omits imported
  games, purchases, and support. Expand/link it during step 9 after approved
  public copy exists; no UI wording was changed during this audit.

## Validation and remaining boundary

Focused validation passed on September 7, 2026:

- `plutil -lint` passed for the source and both packaged manifests.
- Generic iPhone/iPad and arm64 Mac Release builds succeeded with
  `CODE_SIGNING_ALLOWED=NO`. This checks resource packaging, not signing.
- Both built manifests match the source byte-for-byte and contain the intended
  no-tracking/no-collection declarations and the CA92.1 preference reason.
- The iOS app manifest is at the app root; the Mac manifest is in
  `Contents/Resources`, as expected for their bundle layouts.
- Source search and supplemental Release binary import checks identify
  NSUserDefaults in the app, with no direct listed file-stat, boot-time,
  active-keyboard, or disk-capacity API imports in the inspected app/core
  binaries. An empty filtered import result is not a scan failure.
- Build products are under `.build/xcode-step27-entitlements-ios` and
  `.build/xcode-step27-entitlements-macos`. These reused intermediate build
  directories now contain unsigned products; do not treat them as the signed
  checkpoint artifacts recorded on September 6. Rebuild signed artifacts for
  subsequent installation/signing checks.
- Temporary build logs: `/private/tmp/chess-step27-privacy-ios-build.log` and
  `/private/tmp/chess-step27-privacy-macos-build.log`.

No behavior or UI changes were made, so this checkpoint used focused Release
build/resource verification rather than a repeat full exercise/UI gate.
Final signed distribution archive
privacy reports and Apple validation remain part of the later archive step.
The owner approved this assessment. App Store Connect now shows the canonical
Privacy Policy URL and the published product-page statement `Data Not
Collected`. The iOS/iPadOS and macOS version records both use the canonical
Support URL. Reassess and update these answers if the app's data practices or
third-party dependencies change.

## References

Reviewed September 7, 2026:

- [Apple App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- [Apple required-reason API guidance](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [Apple API categories and reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
