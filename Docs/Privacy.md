# Privacy and Data Handling

Reviewed implementation baseline: September 7, 2026, ChessNotationFluency
`4f7f178` and SwiftChessTools `24c66f6`. Reassess this inventory whenever
storage, purchases, networking, or third-party dependencies change. This
document is a data-handling reference, not a live App Store status report.

## Conclusion and App Store answers

Reviewed App Privacy answer: **No, we do not collect data from this app.** No tracking, no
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

## Public Policy and Support

- Privacy: https://www.marktharris.com/apps/chess-notation-fluency/privacy/
- Support: https://www.marktharris.com/apps/chess-notation-fluency/support/
- Contact: Mark Harris, `trickfest@gmail.com`.
- Explain private local/iCloud data, imported metadata, Apple's purchases, and
  deletion limitations in plain language.
- Support emails can include the sender's address, message, and voluntarily
  attached files. Do not promise a retention period or claim the developer
  receives no information through support.
- Website hosting can process ordinary request metadata. Verify deployed site
  behavior separately before making definitive website privacy claims.

## Verification

Inspect source and packaged privacy manifests with `plutil -lint`; compare
each Release bundle's manifest to source and confirm its expected bundle path.
Inspect application/core imports as supporting evidence, not a substitute for
dependency review or signed distribution archive privacy reports.

The reviewed source/build audit declared no tracking, no collected-data
categories, and the CA92.1 UserDefaults reason. Recheck these declarations after
data-practice or dependency changes, and verify live App Store Connect answers
before a submission. Unsigned resource checks do not prove signing or Apple
distribution validation.

## References

Reviewed September 7, 2026:

- [Apple App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- [Apple required-reason API guidance](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [Apple API categories and reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
