# Step 28 App Store Candidate Checklist

Status: Final build candidate accepted on September 18, 2026; product-page and
review-package preparation completed on September 19, 2026. The iOS version is
waiting for Apple's App Preview processing before it can join its draft. Public
App Review submission remains separately gated on owner authorization.

Step 28 turns the release-preparation baseline into the final App Store
candidate. Step 27 remains a historical checkpoint: its statements that no
build had been uploaded were correct when Step 27 closed on September 10.

## 1. Build 1 TestFlight Baseline

Status: Complete as an initial distribution rehearsal.

- iOS/iPadOS and macOS build 1 archives were uploaded to App Store Connect and
  processed successfully.
- Export-compliance answers were saved for both uploaded builds.
- The `Owner Preflight` internal group and `External Beta — Round 1` external
  group were configured.
- External beta review was approved, and the invited external tester was
  notified.
- Hands-on testing exercised the 5,000-game entitlement, restore purchases,
  Family Sharing, representative practice, and release-only presentation.
- Build 1 was not submitted for public App Store review.

Build 1 proved the distribution path. It is not the final submission candidate
because the source project and toolchain were subsequently updated.

## 2. OS 27 And Xcode 27 Compatibility

Status: Complete as a hands-on compatibility smoke test.

The user upgraded iPhone, iPad, and Mac to OS 27, upgraded to Xcode 27, built
and deployed the app from Xcode, and exercised all three platforms without a
warning or observed compatibility defect. Xcode's recommended project settings
were then accepted, and the resulting project change was committed and pushed.

This compatibility pass does not replace the final automated gate or signed-
archive inspection for the new candidate.

## 3. Final Candidate Identity

Status: Selected in source on September 16, 2026.

- App name: `Chess Notation Fluency`
- Marketing version: `1.0`
- Candidate build number: `2`
- App bundle identifier: `com.trickfest.ChessNotationFluency`
- App Store Connect app Apple ID: `6809233054`
- Full Game Library Apple ID: `6810321392`
- Full Game Library United States price: `$4.99`
- Family Sharing: enabled

Build 2 replaces build 1 as the intended public-release candidate. Increasing
the build number allows App Store Connect to accept the new binaries while the
customer-facing version remains 1.0.

## 4. Remaining Engineering Gate

Status: Complete. The automated source-and-bundle gate, signed build 2 archive
inspection, upload, App Store Connect processing, and exact-candidate hands-on
testing all passed.

Before upload:

1. Complete — run the cross-platform validation gate from the final source.
   The expensive 5,000-game Mac audit was run by the user in iTerm and its
   `.xcresult` was independently verified before the remaining 125 Mac unit
   tests were run with that exact test excluded. Together, all 126 Mac unit
   tests passed. The primary iPhone, compact-iPhone, representative iPad, and
   focused OS 27 accessibility evidence also passed after the documented
   repairs and focused reruns.
2. Complete — build the unsigned validation Release products and inspect their
   embedded frameworks, catalog resources, icons, runpaths, fixture exclusion,
   and version `1.0 (2)` identity.
3. Complete — produce new signed iOS/iPadOS and macOS build 2 archives.
4. Complete — inspect signatures, entitlements, architectures, privacy
   manifests, embedded frameworks, release resources, and build identity.
5. Complete — upload both build 2 archives and confirm App Store Connect
   processing. On September 18, 2026, both uploads completed successfully,
   Apple marked both upload records `Complete`, and the iOS/iPadOS and macOS
   builds advanced to `Ready to Submit` after export compliance was recorded
   as `None of the algorithms mentioned above`.
6. Complete — add both processed build 2 binaries to the `Owner Preflight`
   internal group, save the platform-specific `What to Test` guidance, and
   install the exact TestFlight candidate on iPhone, iPad, and Mac.
7. Complete — finish the final hands-on regression on the exact candidate.
   The user accepted build `1.0 (2)` after the following checks passed:
   - release identity and presentation on all three platforms, with no
     development timestamp or design brush
   - representative iPhone, iPad, and Mac practice, including iPad
     friendly-piece reselection and Mac desktop behavior
   - starter/full Library scope, search, game details, and cross-platform
     purchase delivery: purchase on iPhone, automatic entitlement on iPad, and
     Restore Purchases on Mac
   - paid PGN import by mobile paste and Mac file picker, plus imported-game
     availability and deletion behavior
   - iCloud-backed progress and imported-game synchronization across devices;
     variable eventual-sync latency was observed and accepted for version 1.0
   - Progress, Settings, Acknowledgements, Privacy, Support, and Reset
     Statistics safety
   - Light Mode on iPhone and Mac and a successful iPhone VoiceOver practice
     smoke with multiple moves

The final ignored local evidence is retained under
`.build/xcode-step28-build2-final-archives-2026-09-17/`. Both archives completed
Xcode's store validation and both local App Store Connect exports succeeded
without upload. Inspection confirmed:

- `Chess Notation Fluency` version `1.0 (2)` and the expected bundle identifier
- arm64 iOS support for iPhone and iPad, plus universal arm64/x86_64 Mac support
- valid nested app/framework signatures and an Apple-issued Mac installer chain
- Production iCloud entitlements on both exports, with Mac App Sandbox and
  read-only user-selected file access retained
- one packaged privacy manifest per platform and the complete 5,000-game catalog
- no StoreKit test configuration or development-build identity
- no Debug-only design-fixture label or paintbrush symbol in either executable

The original archive inspection caught a lingering Practice-screen paintbrush
symbol in both Release executables. That fixture explanation is now compiled
only in Debug, and the artifact assertion was corrected so quiet `grep` cannot
hide a match through an early-pipe termination. Fresh archives and exports made
after that repair passed with zero fixture-string hits.

Final local-export SHA-256 values:

- iOS/iPadOS IPA:
  `552056984067ab408276a6cc4da799faf817f5e30c43abc8570a01d8ca517f82`
- macOS PKG:
  `e6093d60e9d825fefec672cdbf7b2885d13256d3cdd5f1db2af1df16808ede13`

Both build 2 platform binaries are in the internal `Owner Preflight` group and
were installed and accepted as the final binary candidate. Neither has been
submitted for public App Review.

## 5. Product Page And Accessibility Presentation

Status: Product positioning and the complete English (U.S.) copy package were
approved on September 18, 2026. The visual storyboard and capture plan were
owner-approved on September 19, 2026, in
`Docs/AppStoreVisualStoryboard.md`. The isolated source-identical Release
capture environment and controlled three-session profile are recorded in
`Docs/AppStoreCaptureEnvironment.md`. All 18 screenshots and all three App
Previews were then captured, finished, inspected, owner-approved, uploaded, and
accepted by App Store Connect. The approved copy, supporting URLs, categories,
age rating, review notes, and privacy disclosures are saved in App Store
Connect. Accessibility declarations are recorded as drafts; App Store Connect
will not allow them to be published until the first app release.

- Complete — freeze and verify the exact capture candidate, archive hashes,
  Release presentation, and environment boundary in
  `Docs/AppStoreCaptureBaseline.md`.
- Complete — establish the ignored raw/working/final media workspace,
  21-asset manifest, preservation rules, and production-tool inventory in
  `Docs/AppStoreMediaWorkspace.md`.
- Complete — approve the six-screen, three-platform screenshot story and the
  iPhone-led App Preview plan in `Docs/AppStoreVisualStoryboard.md`.
- Complete — erase existing simulator contents; create dedicated iOS 27
  iPhone/iPad devices; build and inspect source-identical Release products;
  isolate the Mac capture app from production iCloud; and create, preserve, and
  visually preflight the controlled capture data specified by the storyboard.
- Complete — capture the append-only raw screenshots and App Preview footage;
  finish and independently inspect the 18 screenshots and three approximately
  25-second videos; obtain owner approval; and upload one preview plus six
  screenshots for each of iPhone, iPad, and Mac. The paid Library and Import
  states use genuine StoreKit entitlements. App Store Connect accepted the
  iPhone and iPad media directly and accepted the Mac preview after it was
  re-encoded with the required enabled silent AAC delivery track.
- Complete — finalize the app name, subtitle, promotional text, description,
  keywords, support URL, privacy-policy URL, copyright, categories, Full Game
  Library copy, and App Review notes. The approved package is recorded in
  `Docs/AppStoreProductPageCopy.md`.
- Complete — record the platform-appropriate App Store accessibility
  declarations from the validated VoiceOver, Dynamic Type, appearance, motion,
  contrast, keyboard, and pointer behavior. The three declarations remain
  drafts because App Store Connect permits publication only after the first
  app release.
- Complete — inspect the saved iPhone, iPad, and Mac product-page records,
  including accepted media, approved copy, build 2 selection, manual release,
  review contact, and review notes.

## 6. Full Game Library Submission

Status: Ready for Review in an unsubmitted draft.

- Complete — confirm the approved `$4.99` United States price, all-region
  availability, English localization, and Family Sharing.
- Complete — replace the stale `$1.99` review screenshot with the current
  Full Game Library purchase screen and save the complete review notes.
- Complete — add the non-consumable to the iOS draft submission so Apple can
  review the app and its initial in-app purchase together.

## 7. Submission Boundary

Status: Prepared but not authorized.

Public App Review submission is a separate action. Stop after the build 2
candidate, metadata, screenshots, in-app purchase, and review notes are ready.
The macOS `1.0` record and the iOS Full Game Library are staged in separate
platform draft submissions; the iOS `1.0` record joins its draft after Apple's
App Preview processing completes. Obtain explicit user approval before using
either draft's `Submit for Review` action. Both platform versions use manual
release so approval does not immediately publish the app.

After the accepted candidate is final, tag the private repository. Keep the
repository private through the first App Store release.
