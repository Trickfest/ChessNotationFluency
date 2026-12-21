# Privacy and Data Handling

This inventory describes data handled by the app source, not live App Store
status. Reassess it whenever data practices, networking, or dependencies change.

## Conclusion and App Store answers

Reviewed App Privacy answer: **No, we do not collect data from this app.** No tracking, no
tracking domains, and no collected-data categories are declared in the manifest.
This is an assessment of the reviewed implementation under Apple's App Store
definition of collection, not a claim that the app stores no personal data.

Practice and imported-game data stay in app-managed local storage or the user's
private iCloud document storage. There is no developer backend, public/shared
CloudKit database, analytics SDK, advertising SDK,
telemetry endpoint, or developer-controlled upload path in the reviewed code.
Apple's iCloud service handles synchronization. The source has no StoreKit
purchase path.

Apple defines collection in terms of transmission that permits developer or
third-party-partner access beyond servicing a request. Its guidance excludes
on-device processing and says developers are not responsible for disclosing
Apple's own collection. These rules support the proposed answer for the
reviewed private storage and on-device practice processing.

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
| Exercise history | Game/checkpoint IDs, first submitted answer, canonical answer, attempts, outcomes, error categories, response duration, completion time, and practice configuration; app-private profile | `ChessNotationFluencyCore/FluencyProfileRecords.swift` |
| Recent sessions and profile metadata | Session timestamps/counts, random profile/session identifiers, schema and history generation; same private profile | `ChessNotationFluencyCore/FluencyProfileRecords.swift`; `ChessNotationFluencyCore/FluencyProfile.swift` |
| Imported PGN | Normalized PGN including preserved source tags, player names/ratings, event/site/date, moves, and derived training metadata; one private JSON document per game | `ChessNotationFluencyCore/ImportedGameLibrary.swift`; `ImportedGameDocumentStore.swift` |
| Import draft and chosen file | User-entered/pasted text or explicitly chosen file, read through security-scoped access; selection fills editor, explicit Import persists | `ChessNotationFluencyApp/FluencyAppModel.swift` (`loadPGNText`, import); `ChessNotationFluencyApp/ImportPGNView.swift` |
| Bundled catalog and artwork | Shipped local resources; source URLs are metadata, not automatically fetched | `ChessNotationFluencyCore/TrainingCatalogResources.swift`; `SwiftChessTools/Package.swift` |
| Current scoresheet | One device-local game with moves, optional annotations, result and settings plus same-game rollback data in Application Support/PlayAndRecord/Games. Unconfirmed edits stay in memory. Explicit recovery can preserve damaged bytes. | `PlayAndRecord/Core/GameStore.swift` |
| Review hint | Up to three local recording IDs and whether the hint was dismissed. These preferences stay outside the practice profile. | `PlayAndRecord/RecordingEditor.swift` |
| Play & Record preferences | Last mode, side selection, notation and input choices, ratings, matching preference, move variety, speech and score stay on the device. Orientation belongs to the saved game. No rating lookup, account or synchronization. | `PlayAndRecord/Core/GameStore.swift` |
| Engine evaluation and speech | On-device moves and optional score; optional system speech output. No voice recognition, microphone, model downloader or game service. | `PlayAndRecord/Engines` |
| Game export, clipboard and Library copy | Export writes the chosen PGN file. Copy PGN writes a finished recording and marks to the system clipboard only on request. The app never reads the clipboard for this action. Only a confirmed Library copy enters the imported collection. | `ChessNotationFluencyApp/PlayAndRecord/GameResultActions.swift` |
| External acknowledgements links | User-initiated browser links to credited projects; those sites receive normal browser requests | `ChessNotationFluencyApp/FluencySettingsView.swift` |

The normalized personal PGN can retain more identifying source tags than the
Game Info screen displays. The bundled catalog omits player handles for
family-friendly display; personal imports do not use that filter. Content-derived
imported-game hashes and profile UUIDs are internal document identifiers, not
device fingerprints.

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
  games are retained. A practice save changes the latest validated local
  representation; after a reset is visible, pre-reset sessions cannot add old
  results back to it.
- Imported-game deletion removes the selected private game document; it does
  not rewrite previous exercise history or the original user-selected PGN file.
  A private deletion marker retains only the content-derived identifier and
  information needed to order the deletion, not the PGN or its tags. A newer
  explicit import can make the game available again.
- Synchronization is eventual. A disconnected device may still display older
  data until iCloud delivers a reset or deletion. Older app versions do not
  recognize the deletion markers. Do not promise instant deletion from all
  devices, Apple backups, or retained file versions.
- Uninstalling the app is not a guarantee of deleting iCloud data. The policy
  should explain app controls and Apple storage controls without implying that
  the developer can remotely erase the user's private iCloud storage.

## Required-reason API review

The app declares the following use:

| Category | Reason | Usage and owning bundle |
| --- | --- | --- |
| `NSPrivacyAccessedAPICategoryUserDefaults` | `CA92.1` | `RememberedPracticeStore` reads/writes its own preferences using `UserDefaults.standard`; declared in the main app's `PrivacyInfo.xcprivacy` |
| `NSPrivacyAccessedAPICategoryFileTimestamp` | `C617.1` | Bundled resources inside the app container, including Otter’s ONNX model, Arasan network and Syzygy files. Inspect file metadata calls in the linked runtime and tablebase reader for each archive. |

The app's synchronized Xcode source folder includes the manifest in the main
application resource bundle. The same declaration ships on iPhone/iPad and Mac.

**2.0 distribution check:** Review [Apple's reporting rules](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
and [approved categories and reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
against the archive. Check static dependencies and SDK manifests separately;
an app declaration does not replace a required SDK declaration. Use the
[source-built runtime](AppleRuntime.md). It carries ONNX Runtime’s declaration
for in-container file metadata, the pinned upstream Abseil manifest and
a CNF declaration for the linked C++ Protobuf Lite configuration. The latter
is not a vendor file. Neither component declares tracking, data collection
or required-reason calls. Reassess this when changing targets, feature
flags or versions. Inspect Arasan and Fathom too. A linked symbol
alone is not proof of a runtime call. Reassess [SDK requirements](https://developer.apple.com/support/third-party-SDK-requirements/)
and reasons if inputs change.

Opening identification, endgame lookup and move prediction use only files in
the app. No position is sent to Lichess. The tablebase downloader and the
opening-index generator are developer tools, not runtime features. The full
opening name and ECO code can appear in PGNs copied or exported by the user.

Separately, `TrainingCatalog` reads `URLResourceValues.fileSize` via
`.fileSizeKey` to validate its bundled archive. Neither is on Apple's current
required-reason API list; do not add a file-timestamp declaration solely because
the C617.1 reason text mentions file size. Profile `Date` values are app-recorded
events, not filesystem timestamps. Hardware keyboard detection through
GameController is not `UITextInputMode.activeInputModes`.

2.0 adds ChessUCI, OtterEmbedded, ONNX Runtime and ArasanEmbedded to the
app alongside ChessCore and ChessUI. Only the containing app links the
engines, not the practice framework. Do not rely on the old 1.x dependency
assessment for a combined binary. Recheck actual linked libraries, applicable
required-reason APIs, third-party manifests and Xcode's archive privacy report
for each candidate. The development configuration does not add a developer
service or a runtime asset request. See [inputs](PlayAndRecordArchitecture.md#model-delivery).

App-local storage is not a promise to exclude data from OS backups. The local
game can outlive an iCloud identity change on the same device. Explicit
abandonment/replacement retires its recovery backup. Deleting an imported game
does not remove the scoresheet, exported files or copies outside the app.
Before a public 2.0 release, describe this separation on the support and
privacy pages.

## Public Policy and Support

- Privacy: https://www.marktharris.com/apps/chess-notation-fluency/privacy/
- Support: https://www.marktharris.com/apps/chess-notation-fluency/support/
- Contact: Mark Harris, `trickfest@gmail.com`.
- Explain private local/iCloud data, imported metadata, and deletion limitations
  in plain language. The legacy purchase used Apple's payment service and did
  not give the app payment details. Check the public policy against the
  version actually distributed.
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

For local builds the [bundle check](../Scripts/verify-play-bundle.sh) verifies
the app manifest declares no tracking, no collected-data categories, and the
CA92.1 and C617.1 reasons. Independently verify each bundled SDK's manifest,
required reasons and signed archive privacy report before distribution.
Recheck these disclosures after data-practice or dependency changes and
verify live App Store Connect answers before submission. Unsigned resource
checks do not prove signing or Apple distribution validation.

## References

Reviewed September 7, 2026:

- [Apple App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/)
- [Apple required-reason API guidance](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [Apple API categories and reasons](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)
