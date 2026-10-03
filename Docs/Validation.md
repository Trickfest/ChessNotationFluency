# Validation

## Required Local Gate

Run from the repository root:

```sh
Scripts/validate.sh
```

Optional environment overrides select different installed simulators:

```sh
IOS_SIMULATOR_NAME='iPhone 18 Pro' \
COMPACT_IOS_SIMULATOR_NAME='iPhone 17e' \
IPADOS_SIMULATOR_NAME='iPad Pro 13-inch (M5)' \
Scripts/validate.sh
```

Set `RUN_MAC_UI_TESTS=1` to include the representative Mac fixed-stage UI test
when the desktop is available for XCTest automation.

`SKIP_PRIMARY_IOS=1` is reserved for resuming a gate after the primary iPhone
suite and isolated accessibility audit already passed against the same source
revision. Never use it for a fresh or changed release candidate.
`SKIP_COMPACT_IOS=1` has the same restriction for a completed compact-iPhone
phase; a repaired failing case must pass by itself before that checkpoint is
used.

The script performs:

- a preflight check that the local StoreKit fixture remains valid with the
  approved `$4.99` non-consumable while the shared Xcode scheme leaves it
  inactive so ordinary device launches use Apple's Sandbox
- source checks that iPhone/iPad retain the private iCloud entitlement set,
  Mac adds App Sandbox plus read-only user-selected file access, and Xcode
  routes each platform to the intended entitlement file
- iPhone unit tests plus the complete design-fixture and functional UI suites
- the supporting-surface system accessibility audit in a fresh XCTest
  invocation, avoiding stale auditor state after the long primary UI suite
- compact-iPhone portrait and landscape fixed-stage, adaptive Practice,
  immediately available multiple-choice answers, touch-only keypad, move-strip,
  and recovery-control UI tests
- representative iPad fixed-stage, portrait and landscape actual-pane layout,
  adaptive Practice, move-strip, keypad, recovery-control, and regular-width
  Library navigation/column UI tests
- live correct-answer automatic advancement plus touch-only app-keypad,
  injected external-keyboard visibility/shared-buffer policy, and simultaneous
  physical typing with keypad-visible character filtering and Return submission
- Mac unit tests while building the Mac application
- when `RUN_MAC_UI_TESTS=1`, representative Mac training-stage, simultaneous
  physical-keyboard/keypad input, stable Library column, and single-window
  sidebar-to-Settings UI tests
- universal iOS Simulator and arm64 Mac Release builds
- embedded `ChessNotationFluencyCore` framework checks for iOS and macOS
- a Mac runtime-search-path check for the embedded framework
- generated Icon Composer resources and bundle declarations for iPhone, iPad,
  and Mac
- generated Debug build-identity resources for iPhone, iPad, and Mac
- Release catalog resources inside the embedded core frameworks, absence of
  StoreKit test configurations anywhere in either Release app, and absence of
  the Debug-only design fixture from the compiled Release executables

All generated output stays under ignored `.build/xcode-validation`.
The Mac unit-test build disables code signing so that part of the source gate
does not depend on interactive access to a developer certificate. Optional Mac
UI automation retains the project's normal signing settings for its app and
test runner; it may require authorization. Distribution signing and
release-candidate validation remain separate release checks.

## Last Recorded Baseline Evidence

### October 3, 2026 — simultaneous physical keyboard and SAN keypad

Status: Backlog item 9 is implemented on `main` and received hands-on approval
on physical Mac, iPad, and iPhone on October 3, 2026. The user reported no
problems on any of the three platforms. The feature remains unreleased; the
user deferred a new app release until after testing SwiftChessTools changes.
The native answer field remains available when
the app keypad is shown, both input methods share the same buffer, and
keypad-visible physical insertion is restricted to the existing keypad's
case-sensitive alphabet. Delete, native selection/editing, and Return retain
their usual behavior. Hiding the keypad restores unrestricted keyboard-only
entry. No shared-package change or global keyboard event monitor was added.

Focused checks against the final app source:

- Mac Debug app/core build and all 11 `SANInputStateTests` passed.
- iPad Pro 13-inch (M5), iOS Simulator 27: all 11 input-state unit tests and
  four functional UI checks passed. The UI checks cover simultaneous typing
  and keypad taps, unsupported character rejection, Delete and Return,
  next-prompt focus, shared-buffer/keypad visibility and fixed-stage geometry,
  touch-only keypad input without a software keyboard, and pause/resume during
  the correct-answer cue.
- Mac UI automation is **not accepted as passing**. Two unsigned attempts
  failed before the test runner connected. Retrying with the repository's
  normal signing settings started the runner, but all three selected UI tests
  failed at the initial live-session marker after clicking Start Practice,
  before reaching their keyboard assertions. The captured hierarchy remained
  on Home; the cause of that navigation failure is not established.
- `git diff --check` and `bash -n Scripts/validate.sh` passed. The simultaneous
  input UI regression is included in the representative iPad and optional Mac
  validation matrix for future gates.

Evidence is retained in the ignored `.build/item9-mac-ui-retry.xcresult`,
`.build/item9-ipad-final.xcresult`, and `.build/item9-mac-signed-ui.xcresult`
bundles and matching logs. This was a focused feature check, not a complete
release gate or another exhaustive catalog audit.

Hands-on checklist supplied for Mac and iPad with Magic Keyboard attached
(user sign-off received above; retained for future regression review):

1. Build and run the current `main` source from Xcode. Start a Board to SAN,
   Type, three-round practice session. Show the app keypad using its toggle
   (or the Mac Practice menu).
2. Without tapping the answer field first, type SAN. Use uppercase piece
   letters and lowercase files, such as `Nf3`. Mix physical typing with keypad
   taps in the same answer; check Delete and the keypad's Clear control.
3. Try unsupported characters such as `Z`, `P`, `0`, `9`, a space, or `!`.
   While the keypad is shown, they should not change the answer or count as an
   attempt. Castling uses capital `O`, not zero.
4. Submit a correct answer with Return. Continue typing at the next prompt
   without tapping the field. Replay a move and pause/resume once; partial
   answers should remain intact and input should resume normally.
5. Hide and show the keypad with a partial answer present. Preserve the
   buffer and board geometry. Hidden-keypad entry remains unrestricted; on
   iPad, the system software keyboard must not cover the board.
6. Try a short Mixed session, then detach the iPad keyboard and confirm normal
   touch-only keypad input still works. The previously accepted physical-iPad
   Full Keyboard Access Tab-order limitation remains outside this change.

### Step 28 build 2 candidate transition

Status: Final build 2 candidate accepted as of September 18, 2026. The
iOS/iPadOS and macOS build 1
archives were uploaded and processed as a TestFlight distribution rehearsal,
export compliance was recorded, and the external beta was approved. Hands-on
testing exercised representative release workflows, purchases, restore, Family
Sharing, and the complete 5,000-game entitlement. No public App Store review
submission occurred.

After build 1, the user upgraded iPhone, iPad, and Mac to OS 27 and Xcode 27,
built and deployed the app on all three platforms, and observed no compatibility
problem or build warning. Xcode's recommended project settings were accepted.
The final candidate remains marketing version `1.0` and advances to build `2`.
The build 2 automated platform matrix, Mac unit suite, unsigned Release builds,
direct source-bundle inspection, signed archives, and local App Store Connect
exports are complete. On September 18, both platform archives were uploaded,
processed successfully, and cleared their export-compliance prompts with
`None of the algorithms mentioned above`. Both were then added to the internal
`Owner Preflight` group, installed through TestFlight on iPhone, iPad, and Mac,
and accepted after the exact-candidate hands-on regression passed. Current
progress is recorded in
`Docs/Step28AppStoreCandidateChecklist.md`.

The accepted hands-on evidence covers release identity and presentation;
representative practice on all three platforms; Library search and scope;
purchase on iPhone, automatic entitlement delivery on iPad, and Restore
Purchases on Mac; paid PGN import through mobile paste and the Mac file picker;
eventual iCloud synchronization; supporting screens and public links; Reset
Statistics safety; Light Mode on iPhone and Mac; and a multi-move iPhone
VoiceOver practice smoke. The observed variability in iCloud propagation was
accepted for version 1.0 and recorded as a possible post-1.0 enhancement rather
than a release defect.

The first OS 27 gate pass exposed and then focused validation confirmed narrow
compatibility repairs for the always-available iPhone Library search field,
high-contrast paid Library actions, and the short-landscape answer panel. The
landscape functional tests retain their real move-entry assertions while using
a coordinate-tap fallback only when the OS 27 XCTest accessibility bridge
reports a visible enabled keypad control as non-hittable.
Xcode 27 also intermittently reports the enabled `Import PGN…` label as a
contrast failure even though its attached element capture shows white text on
the fully opaque dark-teal prominent-button background. The audit handler
exempts only that exact label/type/issue combination; all other Library and
supporting-surface audit findings remain failures.

The first signed archive inspection also exposed a genuine Release-boundary
gap: an old Practice-screen fixture explanation left `paintbrush.pointed` in
both distribution executables even though the fixture path was unreachable in
ordinary Release use. The explanation is now Debug-only. The validation script
also consumes the complete `strings` stream rather than using quiet `grep`
under `pipefail`, preventing an early pipe termination from converting a real
match into a false pass. Fresh signed build 2 archives and local App Store
Connect exports then passed identity, architecture, nested signature,
Production-iCloud entitlement, sandbox, privacy-manifest, framework, icon,
5,000-game resource, StoreKit-fixture exclusion, development-identity
exclusion, and zero fixture-string checks. Evidence is retained under
`.build/xcode-step28-build2-final-archives-2026-09-17/`. Those exact signed
archives were uploaded on September 18 and completed App Store Connect
processing without an upload error.

### Step 27 Release archives and local distribution exports

Status: Complete on September 10, 2026. Signed generic iOS and macOS Release
archives completed successfully. Direct archive inspection confirmed version
`1.0 (1)`, the expected bundle identifier, correct platform architectures,
valid signatures, the intended iCloud and Mac sandbox entitlements, correct
embedded-framework layout, and the complete 5,000-game catalog.

Local App Store Connect exports also completed successfully without uploading.
Their packaged apps use the Production iCloud environment, preserve the Mac
App Sandbox and read-only user-selected-file permission only on Mac, and omit
the local StoreKit configuration, development-build identity, and Debug design
fixture. Xcode Organizer generated both aggregate privacy reports; the reports
contain no collection or tracking entries, matching the packaged manifests.

The locally exported archived iOS app was installed and launched on the
physical iPhone and iPad. The user confirmed all 5,000 games, completed a
practice session on each device, verified About shows `1.0 (1)`, and confirmed
that neither the development timestamp nor design brush is present. The
archived and locally exported Mac app also launched successfully; direct smoke
coverage included Home, Library, Settings, version display, and safe entry to
and exit from Practice.

Evidence is retained under the ignored directory
`.build/xcode-step27-final-archives-2026-09-10/`. No build was uploaded or
submitted. Server-side App Store validation, upload, and TestFlight belong to
Step 28.

### Step 27 live privacy and support integration

Status: Complete on September 9, 2026. The About area exposes the approved
public Support page, and its in-app Privacy screen links to the approved public
policy while summarizing local/private-iCloud storage, Apple-managed purchases,
and the absence of advertising, analytics, and a developer account system.

The focused iPhone test passed its one link-availability case. The focused Mac
run passed both Settings/Support and in-window Privacy navigation cases:

- `.build/xcode-step27-live-links-ios/Logs/Test/Test-ChessNotationFluency-2026.09.09_08-03-45--0500.xcresult`
- `.build/xcode-step27-live-links-macos/Logs/Test/Test-ChessNotationFluency-2026.09.09_08-08-14--0500.xcresult`

Live HTTPS checks passed for the canonical overview, privacy, and support
routes. App Store Connect readback confirms the matching iOS/iPadOS and macOS
Support URLs, the shared Privacy Policy URL, and the published `Data Not
Collected` response. This focused pass did not repeat the complete Step 25
gate; final signed-archive privacy reports remain part of the distribution
archive checkpoint.

### Step 27 platform entitlements and Mac sandbox

Status: Complete on September 6, 2026. Automatic Release signing resolves to
team `LVYMXM9579` and bundle identifier
`com.trickfest.ChessNotationFluency`. iPhone/iPad keep the established private
iCloud document-container entitlements. Mac uses a separate entitlement file
with the same iCloud container plus App Sandbox and the minimum read-only
user-selected-file permission required by Import PGN.

The Apple Developer App ID audit confirmed iCloud and CloudKit support with
exactly `iCloud.com.trickfest.ChessNotationFluency` assigned. Development-signed
generic iPhone/iPad and arm64 Mac Release builds succeeded. Their embedded
profiles and compiled DER entitlements contain the expected team, app, and
iCloud identifiers; the sandbox and read-only file key appear only in the Mac
product. The signed Mac Release app then launched, loaded its existing private
iCloud profile, and used the standard file picker to stage an external temporary
PGN in the import editor without saving it. The temporary file was removed.

All eight focused `ImportedGameLibraryTests` passed. Their result bundle is:

- `.build/xcode-step27-entitlements-macos-tests/Logs/Test/Test-ChessNotationFluency-2026.09.06_16-41-45--0500.xcresult`

Distribution archive signing, export, installation, and validation remain a
later Step 27 checkpoint.

### Step 27 release identity

Status: Source identity locked on September 6, 2026. All Debug and Release app,
framework, unit-test, and UI-test configurations use marketing version `1.0`
and build `1`. The customer-visible About assertion expects `1.0 (1)`. The app
name, bundle identifier, and non-consumable product identifier remain unchanged.
The local StoreKit price was revised from the Step 27 `$1.99` checkpoint to
`$4.99` on September 13, 2026, matching the current production-price decision.
App Store Connect registration is a separate account-side release check. The
focused About-screen UI test passed, as did
universal iOS Simulator and arm64 Mac Release builds. Direct inspection of both
Release property lists confirmed the display name, `1.0` version, build `1`,
and app bundle identifier. The focused UI result is retained at:

- `.build/xcode-step27-release-identity/Logs/Test/Test-ChessNotationFluency-2026.09.06_07-48-55--0500.xcresult`

### Step 26 complete device and workflow gate

Status: Complete on August 31, 2026. The user approved all seven groups in the
concise hands-on matrix on current iPhone, iPad, and Mac development builds:
representative practice and summaries, iPad adaptation, Mac input and
navigation, background/termination behavior, sequential and offline iCloud
synchronization, imported-game synchronization and deletion, and Reset
Statistics propagation.

The review reused already accepted physical-device evidence from Steps 19, 21,
23, and 24. It did not repeat disruptive iCloud sign-out scenarios or manually
search the catalog for every SAN feature already covered by the automated gate.
After the initial sign-off, app commit `8776ac1` fixed purchase delivery and
Library-scope restoration, while SwiftChessTools commit `24c66f6` made a second
friendly-piece selection restart source selection without recording an error.
The user verified those follow-up behaviors before Step 26 was closed. The full
accepted matrix and boundary are recorded in
`Docs/Step26DeviceWorkflowChecklist.md`.

### Step 25 complete automated gate

Status: Complete on August 31, 2026, using Xcode 26.6 on macOS 26.6.2 with iOS
and iPadOS 26.5 simulators. All current tests and shipping-artifact assertions
are accounted for:

- the primary iPhone 17 Pro run completed 173 tests and two existing intentional
  skips before the machine was stopped during the formerly duplicated exhaustive
  catalog audit; the current iOS-only invocation verifies that audit is now the
  third intentional skip, giving 176 covered cases with 173 passes and three
  intentional skips
- iPhone 17e passed all 12 compact portrait/landscape, keypad, move-strip,
  multiple-choice, recovery, and adaptive-Practice cases
- iPad Pro 13-inch (M5) passed all nine representative layout, input, recovery,
  and Library cases
- Mac passed 125 non-exhaustive unit cases, while the preserved current-core
  distractor result passed its eight focused cases including the 53-minute
  all-5,000-game every-move audit; after accounting for the seven overlapping
  focused cases, all 126 unique Mac unit cases passed
- two unaffected representative Mac UI cases passed in the initial run; the
  Library case then passed alone after its assertion was corrected to measure
  the real detail-column span instead of a one-point accessibility presence
  marker, accounting for all three representative Mac UI cases
- universal iOS Simulator and arm64 Mac Release builds succeeded
- StoreKit scheme resolution, Debug framework/icon/build-identity assertions,
  Debug and Release Mac framework runpaths, Release catalog resources, complete
  Release-bundle StoreKit-fixture exclusion, and compiled Debug-design-fixture
  exclusion all passed

The result bundles retained for this composite checkpoint are:

- `.build/xcode-validation/iphone/Logs/Test/Test-ChessNotationFluency-2026.08.30_20-26-48--0400.xcresult`
- `.build/xcode-step25-resume-iphone-skip/Logs/Test/Test-ChessNotationFluency-2026.08.31_07-52-15--0400.xcresult`
- `.build/xcode-validation/compact-iphone/Logs/Test/Test-ChessNotationFluency-2026.08.31_07-53-21--0400.xcresult`
- `.build/xcode-validation/ipad/Logs/Test/Test-ChessNotationFluency-2026.08.31_08-03-32--0400.xcresult`
- `.build/xcode-step25-focused-mac/Logs/Test/Test-ChessNotationFluency-2026.08.30_18-49-30--0400.xcresult`
- `.build/xcode-validation/macos/Logs/Test/Test-ChessNotationFluency-2026.08.31_08-19-07--0400.xcresult`
- `.build/xcode-validation/macos-ui/Logs/Test/Test-ChessNotationFluency-2026.08.31_08-10-42--0400.xcresult`
- `.build/xcode-validation/macos-ui/Logs/Test/Test-ChessNotationFluency-2026.08.31_08-17-30--0400.xcresult`

This gate exposed a real app-core defect before completion: lowercase `b` in a
pawn capture such as `bxc8=Q+` could be mistaken for a bishop marker while
constructing notation-focused choices. The canonical SAN parser now preserves
that b-file capture/promotion structure, and a focused regression accompanies
the exhaustive audit. The other two issues surfaced during the resumed run
were validation-code defects rather than product defects: the Mac Library test
measured an invisible presence marker, and the new Release checks initially
looked for framework-owned catalog resources at the app root. Both checks now
inspect the real shipping structures.

### Historical Step 19 baseline

The Step 19 implementation passed the complete automated gate on August 21,
2026, with Xcode 26.6 on macOS 26.5.2. The destinations and results were:

- iPhone 17 Pro simulator, iOS 26.5: 138 total cases, with 137 passed and one
  intentionally skipped regular-column Library assertion because compact
  iPhone navigation has no regular split columns
- iPhone 17e simulator, iOS 26.5: 12 of 12 compact portrait/landscape
  fixed-stage, keypad, move-strip, multiple-choice, recovery, and adaptive
  Practice tests passed
- iPad Pro 13-inch (M5) simulator, iPadOS 26.5: nine of nine fixed-stage,
  actual-pane, move-strip, keypad, recovery, adaptive Practice, and Library
  tests passed
- arm64 Mac, macOS 26.5.2: 101 of 101 unit tests passed while building the app
- the optional Mac UI suite passed three of three representative training,
  Library, and Settings tests
- every framework embedding, Mac runpath, Icon Composer resource, bundle
  declaration, and generated Debug build-identity assertion passed

The authorized Mac UI suite reopened the single main window through the
permanent Go command when XCTest supplied a menu-only launch. Step 19 keeps that
command available while the profile is still resolving, which prevents the
closed-window restoration deadlock found during this gate. The suite entered a
real session in the physical-keyboard-first layout, toggled the optional keypad
through the native Practice menu, and verified that the board and response-deck
frames did not change. It also proved that Library keeps its game-list and
detail columns through selection and window resizing. Its Settings assertion
covered the then-current native utility window; Step 22 supersedes that
presentation with the main-window Settings destination.

The user completed the Step 18 hands-on review on August 21, 2026. That review
confirmed that a completed session updates the real temporary exercise/session
counts in Session Summary and Settings, Progress remains a truthful saved-
history boundary, Reset Statistics remains disabled, and relaunch clears the
temporary history as documented. Step 18 is approved and complete.

The result bundles are:

- `.build/xcode-validation/iphone/Logs/Test/Test-ChessNotationFluency-2026.08.21_09-48-01--0400.xcresult`
- `.build/xcode-validation/compact-iphone/Logs/Test/Test-ChessNotationFluency-2026.08.21_10-10-30--0400.xcresult`
- `.build/xcode-validation/ipad/Logs/Test/Test-ChessNotationFluency-2026.08.21_10-20-18--0400.xcresult`
- `.build/xcode-validation/macos-ui/Logs/Test/Test-ChessNotationFluency-2026.08.21_10-42-55--0400.xcresult`
- `.build/xcode-validation/macos/Logs/Test/Test-ChessNotationFluency-2026.08.21_10-44-15--0400.xcresult`

Each Debug target build generates a fresh UTC timestamp and eight-character
random token in `DevelopmentBuildIdentity.plist` inside the built app bundle.
The validation gate checks the resource on all three platforms. Generation
uses a sandboxed Xcode build phase with a declared source-script input and
bundle-resource output; it does not edit the repository or replace the
release-controlled `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` values.
The full iPhone UI suite also verified that Home and About displayed the same
generated token while About retained the then-current `0.1.0 (1)` version.
Step 27 subsequently advances the current assertion to `1.0 (1)`.

The adaptive-Practice check proves that direction choices stack in portrait,
share a row when a wide iPhone or iPad pane can fit them, return to a stack for
accessibility text sizes, keep Start Practice immediately visible on the tall
13-inch iPad landscape pane, and retain a scrollable path to the action on a
low-height iPhone landscape pane.

The fixed-stage checks prove that the board, response deck, and move strip keep
their frames through correction, replay, reveal, correct-answer handoff, and the
next exercise; vertical swipes do not move the standard training composition.
They also require a stacked response deck to stay centered with the board and
to share its exact width when the board is wide enough for the fixed keypad. On
a shorter standard-size iPhone, the deck may use the slightly wider available
pane to preserve one-screen input; side-by-side response columns remain
independently sized.
They also verify all 33 keypad controls are immediately available in five rows,
at least 44 points high, and nonoverlapping. The move strip sits directly below
the board at exactly its width, keeps the active SAN redacted, and follows newly
played moves.

The compact multiple-choice checks play through a real three-move catalog
slice, verify that all four third-move choices are visible without a
test-initiated scroll, and confirm that the choices plus `Replay Move` and
`Show Answer` remain nonoverlapping and immediately hittable. Constrained and
Accessibility 3 layouts deliberately open a complete answer presentation
rather than shrinking the board or making the standard stage scroll.

This evidence supersedes the August 19 Step 16 baseline and every focused
Step 17 refinement run that followed it. Automated iPhone and iPad evidence
remains simulator-based; the user's hands-on Step 17 review covered the live
iPhone, iPad, and Mac supporting screens and Library adaptations before the
gate was run.

## Direct-Launch And Design-State Checks

After the gate, resolve the available simulator identifiers with:

```sh
xcrun simctl list devices available
```

Install and launch the iPhone product:

```sh
xcrun simctl boot <iPhone-UDID>
xcrun simctl bootstatus <iPhone-UDID> -b
xcrun simctl install <iPhone-UDID> \
  .build/xcode-validation/iphone/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app
xcrun simctl launch <iPhone-UDID> com.trickfest.ChessNotationFluency
```

Install and launch the iPad product:

```sh
xcrun simctl boot <iPad-UDID>
xcrun simctl bootstatus <iPad-UDID> -b
xcrun simctl install <iPad-UDID> \
  .build/xcode-validation/ipad/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app
xcrun simctl launch <iPad-UDID> com.trickfest.ChessNotationFluency
```

Launch the Mac product:

```sh
open -n \
  .build/xcode-validation/macos/Build/Products/Debug/ChessNotationFluency.app
```

The default launch opens Home in the live, catalog-backed application path.
Use that ordinary launch for the Step 16 regression review described below.

## Step 16 Hands-On Review

Status: Complete on August 19, 2026. The user completed hands-on review across
iPhone, iPad, and Mac, including the iPad Magic Keyboard path. The full gate
then passed with the exact evidence recorded above.

Review an ordinary launch on the available platforms:

1. Confirm Home says `Start Practice`, displays the complete remembered setup,
   and starts that setup directly. The first-profile default is Mixed, White,
   Type, Any, and 3 rounds.
2. In Mixed/White, confirm White plies are Read & Play and Black plies are Watch
   & Write. In Mixed/Black, confirm the directions reverse. The Board-to-SAN
   answer method applies to every Watch & Write exercise.
3. Confirm 3 rounds produces six graded exercises in Mixed, but three graded
   selected-side exercises in either focused mode while the other ply remains
   automatic. The fixed board, move strip, and response deck must not jump when
   Mixed changes direction.
4. Change Customize Practice and leave without starting; Home must immediately
   show the new setup. Relaunch and confirm Home still remembers it. Confirm
   Full Game clears a previously selected phase to the initial-position setup.
   `Practice Again` must reuse the setup and choose a different eligible game
   when possible.
5. Confirm Opening starts at the initial position. For Black, White's first move
   is the orientation/Watch & Write ply before Black's first selected-side move.
   Middlegame and Endgame must still begin from their curated real-game context.
6. Confirm Full Game makes phase inapplicable, starts from the initial position,
   follows the PGN to its actual ending, and does not invent a Black reply when
   the game ends after White's move.
7. End a session in the middle of a round and verify that the summary reports
   completed rounds and exercises honestly, with separate Read & Play and Watch
   & Write results.
8. Terminate the app during a session and relaunch. Start Practice must begin a
   fresh session; no persistent Resume Practice action or unfinished-session
   restoration should appear.

This review and its August 19 `Scripts/validate.sh` gate remain the Step 16
closing evidence. Step 17 has since completed with the newer full-gate evidence
recorded above.

## Step 17 Catalog And Supporting-Screen Evidence

Status: Complete on August 20, 2026. The user completed hands-on review of the
live supporting screens and platform-specific Library behavior, then authorized
the complete `Scripts/validate.sh` gate. The gate passed with the exact evidence
recorded above. Step 18 was subsequently authorized and completed the newer
full-gate evidence recorded above.

Step 17 expands the offline catalog from four to 48 complete CC0 Lichess
games. The 44 additions were selected from the January 2013 standard rated
archive with the offline `Tools/CatalogCurator` workflow. Across the complete
catalog there are 45 distinct opening tags, both-player ratings range from 1613
through 2113, all 48 manifest resources have a matching PGN, and the catalog
declares 96 Opening, 96 Middlegame, and 90 Endgame perspective-specific
checkpoints. Runtime loading parses manifest/header metadata first and replays
only the game selected for practice; the integrity audit still parses and
replays every game.

Focused evidence:

- the release `CatalogCurator` build passed, and a streaming rerun against the
  January 2013 archive reproduced all 44 added manifest entries and PGNs
  byte-for-byte
- all 14 `TrainingCatalogTests` passed on Mac, including the complete 48-game
  legality/provenance/feature/checkpoint replay audit and distinct-game coverage
  for every short-session combination
- the all-bundled-ply distractor-generation sweep passed for the expanded
  catalog
- a generic iOS Simulator `build-for-testing` and the arm64 Mac Debug app build
  succeeded
- the focused iPhone 17 Pro live-screen test passed, verifying the 48-game Home
  count, truthful empty Progress boundary, Library search into an added game,
  catalog-backed Game Info, and the permanent working Import PGN flow
- focused regular-width Library checks passed on iPad Pro 13-inch and Mac,
  verifying the initial bounded sidebar/game-list/detail geometry and the same
  stable geometry after navigating away from and back to Library; the Mac test
  additionally selected the second catalog game without permitting a divider
  jump, then resized the live window and verified that neither Library pane
  disappeared
- the same focused Library check passed on iPad mini portrait, verifying that
  the narrow actual Library pane presents a single game list and that selecting
  a different game pushes directly to Game Info instead of requiring the user
  to reveal a hidden detail column
- the earlier focused Mac Settings-discovery check activated the separated
  sidebar row and verified the then-current native Settings utility window;
  Step 22 supersedes that presentation with the main-window destination

The focused result bundles are:

- `.build/xcode-step17/Logs/Test/Test-ChessNotationFluency-2026.08.20_08-01-26--0400.xcresult`
  — 14 of 14 catalog tests passed
- `.build/xcode-step17/Logs/Test/Test-ChessNotationFluency-2026.08.20_08-08-25--0400.xcresult`
  — one of one all-bundled-ply distractor sweep passed
- `.build/xcode-step17-ui/Logs/Test/Test-ChessNotationFluency-2026.08.20_08-07-11--0400.xcresult`
  — one of one focused live supporting-screen UI test passed
- `.build/xcode-step17-library-ipad/Logs/Test/Test-ChessNotationFluency-2026.08.20_13-06-34--0400.xcresult`
  — one of one focused regular-width iPad Library geometry test passed
- `.build/xcode-step17-library-ipad-mini/Logs/Test/Test-ChessNotationFluency-2026.08.20_13-04-48--0400.xcresult`
  — one of one focused iPad mini actual-pane Library navigation test passed
- `.build/xcode-step17-library-mac-selection/Logs/Test/Test-ChessNotationFluency-2026.08.20_12-45-00--0400.xcresult`
  — one of one focused Mac selection-stability, resize, sidebar, and Library split-restoration test passed
- `.build/xcode-step17-mac-settings/Logs/Test/Test-ChessNotationFluency-2026.08.20_12-56-56--0400.xcresult`
  — one of one focused Mac sidebar-to-native-Settings test passed

The catalog resource README and `Tools/CatalogCurator/README.md` document the
data-only addition path. The focused bundles above remain useful diagnostic
evidence; the complete cross-platform results in Last Recorded Baseline Evidence
are the Step 17 closing gate.

## Step 15 Functional Learning-Loop Review

Status: Approved on August 16, 2026. The user exercised the current learning
loop and UI across iPhone, iPad, and Mac and approved the Step 15 checkpoint.
The procedure below is the historical Step 15 regression reference; Step 16
changes its Home wording, defaults, length semantics, and available modes.

Use the built iPhone and iPad products in simulators and the Mac product on the
Mac. Start each application without a `-designState` or legacy `-prototype…`
argument so the review exercises product behavior rather than a visual fixture.

On at least one iPhone simulator:

1. From Home, choose `Start Practice` and confirm one action reaches a real
   three-move exercise backed by one of the 48 bundled games.
2. In touch-only typed Board-to-SAN practice, confirm the app keypad and its
   integrated Check action are immediately available without summoning Apple's
   software keyboard. Enter an intentionally noncanonical answer. Confirm the
   first attempt is marked incorrect, the feedback explains the notation issue,
   and the move strip and source timeline do not advance.
3. Before submitting another answer, enter a partial SAN and choose
   `Replay Move`. Confirm the board briefly restores the pre-move position,
   returns through the same source move, and retains both the partial answer and
   the current exercise. Use a capture exercise to verify the captured piece is
   visible again before the replay. Confirm the board and response-deck frames
   are unchanged before, during, and after the replay.
4. Edit or clear that same answer and submit the canonical SAN. Confirm one
   brief `Correct` cue appears, no Continue tap is required, and the opponent's
   actual source-game reply appears before the next learner move. During the
   short handoff, confirm the response deck shows only a centered activity
   indicator with no clipped transient text. The one-line
   move strip should advance in White/Black order and follow the current move.
5. In another Watch & Write exercise, choose `Show Answer`. Confirm the
   canonical SAN appears as an answer rather than green `Correct`, Continue
   remains explicit, and the summary counts the exercise as `Revealed` without an
   attempt or first-try credit when nothing was submitted.
6. Complete all three learner moves and open the concise session summary. Check
   its Rounds, Exercises, First try, Attempts, and Revealed totals against what
   you just did; Revealed must remain visible when it is zero. Confirm `Done`
   and `Practice Again` have equal button frames and that the
   secondary action remains visibly button-like in dark mode, then return Home.
7. Open `Customize Practice` and sample both perspectives, all four phase
   choices, 3/5/10-move lengths, multiple choice, and SAN-to-Board. For
   SAN-to-Board, confirm a wrong or illegal board attempt leaves the source
   position in place. Choose `Show Move` and confirm the canonical source move
   is presented without green `Correct` or false learner credit, then Continue
   through the opponent's real reply.
8. Pause and resume a session, then start another and end it early. Confirm the
   early summary retains only work completed during that in-memory session.

Repeat representative Start Practice and configuration launches on the iPad
simulator and Mac. Pay particular attention to board fit, the selected-side
orientation, the move strip's redacted active cell, keypad visibility,
Return-to-submit on Mac, and the fixed stacked, side-by-side, and short-wide
layouts. Verify that submitting, receiving correction, replaying, revealing,
advancing, and beginning the next prompt never vertically scroll the standard
training stage or resize its board. Resize or rotate the available pane across
narrow and wide shapes rather than treating iPhone and iPad model names as the
layout input. In a deliberately constrained or accessibility layout, confirm
that the answer presentation is intentional and complete rather than a clipped
or internally scrolling version of the standard stage.

On touch-only iPhone and iPad paths, confirm Apple's software keyboard never
appears and every keypad key plus the integrated submit action is immediately
reachable. When a physical keyboard is available, confirm the hardware-
keyboard entry surface can type, delete, and submit immediately after a cold
launch; manually showing the app
keypad must retain the partial answer and keep physical input working.

Step 19 replaces Step 18's deliberate in-memory boundary with one durable,
hidden app-managed profile. Ordinary live exercises and completed/early
sessions are saved with coordinated atomic writes, and Progress, summary, and
Settings surfaces reopen the resulting history. iCloud-capable launches use the
private ubiquity container automatically; signed-out or iCloud-disabled launches
use private Application Support storage. An indeterminate iCloud state with no
usable local profile must show Retry and must not create a replacement history.
Step 20 implements current-version iCloud conflict cleanup, Reset Statistics,
and the remaining record-derived Home and Progress statistics. Step 21's
purchase and shipping-catalog work is complete and approved. Step 23 implements
PGN import as a Full Game Library feature: its permanent control is disabled for
starter access, while unlocked learners can paste PGN text or choose a file and
then browse synchronized personal games in Library. Reset Statistics becomes available only
when saved history exists and the app can validate the coordinated current
profile before removing obsolete conflict versions.

## Step 18 Profile-Domain Evidence

Status: Complete on August 20, 2026. The storage-independent
profile domain now records stable session/exercise identifiers, timestamps,
game/checkpoint/source-ply context, selected and actual training modes, first
submissions, resolutions, attempts, response time excluding explicit in-session
pauses, SAN features, and diagnosed error categories. Aggregates are
reconstructed solely from detailed
records. The complete current document is the strict public schema version 1;
missing, version-zero, incomplete, future-version, and inconsistent
record/session documents are rejected rather than migrated.

Thirteen focused Mac unit tests cover record mapping, Mixed-direction facts,
exact aggregate reconstruction, JSON round trips and schema rejection, stable-ID
idempotence/conflicts, session relationships, and guarded Reset Statistics
semantics. Two focused iPhone 17 Pro live journeys also pass after verifying
that corrected and revealed three-exercise sessions populate one real temporary
session. The complete cross-platform gate then passed the exact primary-iPhone,
compact-iPhone, iPad, Mac UI, and Mac unit counts recorded above, together with
all framework-embedding, Mac-runpath, icon, bundle, and generated build-identity
checks.

## Step 19 Durable-Profile Evidence

Status: Implemented and through the complete automated cross-platform gate on
August 21, 2026. The signed-device, same-account iCloud checkpoint also passed
hands-on review that day, and the user approved Step 19 as complete.

Twenty-four focused Mac tests cover creation and automatic reopening in private
local storage, creation in the private iCloud location, verified local-to-iCloud
promotion, newest-history selection for independently created profiles,
deterministic UUID tie breaking, temporary-cloud refusal without replacement
creation, legitimate local fallback during a temporary outage, round-trip save
verification, failed-save rollback, corrupt-cloud protection, definitive
sign-out continuity from an active downloaded cloud profile, and strict schema
round trips. A focused iPhone functional UI
test completed a session, terminated the process, relaunched the same functional
profile, and verified one durable session plus three exercises in Progress. A
signed Mac build also passed and its embedded entitlements were inspected for
the expected application identifier, private iCloud container, CloudDocuments
service, ubiquity container, team identifier, and Debug entitlement.

The complete automated gate passed with the exact counts and result bundles in
Last Recorded Baseline Evidence. In the signed checkpoint, the user completed a
session on iPhone, verified it appeared on iPad, completed a second session on
the iPad in Airplane Mode, and confirmed that session synchronized back to the
iPhone after reconnection. The Mac then opened with both sessions, contributed
a third session, and all three platforms reported the expected three sessions
and accurate exercise, attempt, and progress totals.

The user chose not to sign out of iCloud merely to force the disruptive local
fallback/reenable path and did not deliberately manufacture the transient
indeterminate state. The focused automated coverage for sign-out continuity,
local-to-iCloud promotion, and temporary-cloud refusal was accepted for those
low-frequency recovery paths. This is the approved Step 19 boundary.

For a future signed regression pass, verify in order:

1. Finish a short session on the first device and confirm Progress retains it
   after force-quitting and relaunching.
2. Open the app on the second and third devices and confirm the same saved
   exercise/session counts appear without a picker or profile choice.
3. Add one session sequentially on each device and confirm the next device sees
   it after iCloud synchronization. Leave the receiving app installed and
   backgrounded rather than force-quitting it; bringing it active while browsing
   should request the newest remote representation and update Home/Progress
   without a relaunch. Background and restore the app during an active practice
   session and again on Session Summary; both should retain their existing
   session state and defer the remote refresh until a later browsing activation.
4. Make an iCloud representation available offline, disconnect networking,
   complete a session, relaunch, and confirm the history remains usable.
5. After cloud history exists, sign out of or disable iCloud and confirm the
   validated active/downloaded history carries into one private local profile
   and persists across relaunch. A clean local-only first launch should also
   create exactly one private local profile.
6. Re-enable iCloud and confirm that local history promotes automatically and
   Settings reports iCloud without exposing a user-visible file.
7. If iCloud resolution is temporarily indeterminate before any usable profile
   is available, confirm the app presents Retry and never creates a second local
   history.

Do not treat these sequential checks as proof of a manufactured real-device
conflict. Step 20 accepts iCloud's current whole-file representation, removes
obsolete `NSFileVersion` alternatives after validating it, and enables Reset
Statistics; custom conflict ranking and deliberately induced real-device
conflicts are excluded.

## Step 20 Current-Version Cleanup And Reset Evidence

Status: Complete on August 22, 2026. The implementation passed the focused
validation below, and the user accepted sustained hands-on intended use as the
checkpoint. The user explicitly waived another complete cross-platform gate
after the recent passing Step 19 gate and accepted the residual validation risk.

The Mac unit suite passed 107 of 107 tests. Its focused store coverage proves
that a valid coordinated current iCloud profile is retained while obsolete
versions are removed, an invalid current profile prevents cleanup, cleanup
failure does not replace current history, confirmed reset preserves identity and
remembered practice choices, active-practice reset is refused, and reset cleanup
failure leaves history unchanged. Record-derived statistics coverage also
checks the new direction, answer-method, mode, perspective, and notation-feature
performance slices.

Two focused iPhone 17 Pro simulator functional journeys passed. One completed a
three-exercise session, relaunched, and found both the Home trend card and the
Progress practice/feature/error breakdowns. The other created durable history,
confirmed Reset Statistics in Settings, verified the action became unavailable
after the reset, and confirmed Progress returned to its truthful empty state.

On August 22, a focused 18-test Mac profile-store run passed after adding
coverage that replaces the current iCloud file externally and verifies a
coordinated reload adopts that delivered representation. Mac and iPhone 17 Pro
simulator builds also pass with the browsing-only launch/foreground fetch. The
short-lived file presenter experiment was removed because it reacted to the
app's own exercise writes and caused practice latency. Actual delivery timing
and the safe active-session deferral remain a signed, same-account device review
because the simulator does not provide representative iCloud document
propagation.

Result bundles:

- `.build/xcode-validation/macos/Logs/Test/Test-ChessNotationFluency-2026.08.21_16-43-10--0400.xcresult`
- `.build/xcode-validation/iphone/Logs/Test/Test-ChessNotationFluency-2026.08.21_16-44-22--0400.xcresult`

## Step 21 Focused Validation Boundary

Step 21 is complete and approved. Focused validation on August 22, 2026
established:

- the Catalog Curator's two Swift tests pass
- all 5,000 manifest records use July 2026 dates, standard rated source games,
  ratings of at least 1600 for both players, contiguous valid packed-resource
  byte ranges, stable game numbers, and exactly two starter entitlements
- all 5,000 packed PGNs contain neutral `White`/`Black` player tags and no
  shipped username metadata; the catalog contains 961 opening labels
- all 15 focused Mac `TrainingCatalogTests` pass, including packed lookup,
  starter/full filtering, declared phase and SAN coverage, and immediate-repeat
  avoidance
- focused iPhone entitlement/Library checks pass for the two-game and 5,000-game
  surfaces, anonymized Game Info without public source links, game-number
  search, starter-disabled and full-library-enabled Import PGN, purchase/restore
  copy, and responsive lazy catalog rendering
- the iPhone Release build succeeds, includes `catalog.json` and
  `games.pgnpack`, and excludes the local `FullGameLibrary.storekit` test file

The local StoreKit purchase/refund UI test is intentionally opt-in through
`CNF_RUN_LOCAL_STOREKIT_UI_TEST=1` and must be run from Xcode. Xcode 26.6's
command-line iOS 26.5 simulator path does not synchronize the active StoreKit
configuration to the test service; the default CLI gate records one intentional
skip rather than reporting a product failure. Locked and unlocked app states
remain covered by the passing focused UI tests.

The user completed hands-on functional review and approved Step 21 on August
23, 2026. The two-game starter path, simulated purchase, full-catalog unlock,
restoration, Library behavior, centralized attribution, and paid Import PGN
boundary behaved as expected. Copy refinements were deferred to Step 22. No
repeat complete cross-platform gate was requested. Do not treat App Store
Connect configuration as locally authorized work.

### Deferred Physical-Device And Keyboard Checks

The repeatable automated iPhone and iPad evidence is simulator-only; no physical
iPhone or iPad validation was performed for this refinement. Injected
keyboard-visibility state tests do not prove attaching and detaching a real
external keyboard or every hardware-key event path. The following
remain manual physical-device checks:

- touch and drag feel on an actual iPhone and iPad
- physical-keyboard connection and disconnection notifications
- automatic keypad hiding and restoration during those transitions
- preserving a partially entered SAN answer while a keyboard is attached or
  removed
- confirming Apple's software keyboard never appears in focused training,
  including while an external keyboard connects, disconnects, or the app
  keypad is manually shown
- typing, deleting, and submitting with a physical keyboard while the app
  keypad remains visible
- hardware-keyboard focus, Return, Escape, and shortcut behavior on iPad

The local Mac remains available for direct physical-keyboard and pointer review.
Record simulator and Mac results separately from this deferred hardware matrix.

### Deterministic Functional UI Launch

The functional UI suite uses the ordinary product path with DEBUG-only
arguments that remove catalog randomness and animation delay:

```text
-functionalUITest
-functionalGameID giuoco-en-passant
-functionalCheckpointID opening-white
-functionalKeyboardDisconnected
-functionalCorrectAdvanceDelay <seconds>
-designReduceMotion
```

That launch still loads and validates the bundled catalog, constructs the real
session engine, grades canonical SAN, replays source-game moves, and produces a
live summary. It is deterministic so the test can complete `e4`, `Nf3`, and
`Bc4` while also checking keypad editing and correction. It is not a visual
design fixture and does not use `-designState`.

The functional replay test selects the same game with
`-functionalCheckpointID middlegame-white`. Its first target is `11.Bxd4`, so
automation can prove that replay restores the captured knight on `d4`, returns
to the same post-capture position, and preserves a partially entered `B`. The
functional suite also verifies that three revealed answers produce `0` first
tries, `0` attempts, and `3` revealed, and that Read & Play's `Show Move` continues
into the real opponent reply.

Additional DEBUG keyboard-state arguments support deterministic visibility
coverage without claiming hardware validation:

```text
-functionalKeyboardConnected
-functionalKeypadShown
-functionalPresentationDelay <seconds>
-functionalCorrectAdvanceDelay <seconds>
```

## Step 22 Integrated Polish Evidence

Step 22 is complete and approved as of August 23, 2026. The user reviewed the
integrated Home, Game Info, Settings, Acknowledgements, storage, and profile-
format refinements across the ordinary product and reported no remaining
polish suggestions.

The final Mac Settings integration received a focused arm64 Mac Debug build and
the representative `testMacSidebarSettingsStaysInMainWindow` UI regression.
That test verified that the application-menu Settings command, sidebar Settings
destination, and Acknowledgements navigation all remain in one main product
window. Both checks passed. This focused evidence and hands-on polish approval
do not replace the explicit accessibility and complete automated gates in
Steps 24 and 25.

## Step 23 Personal PGN Import Review

Status: Complete and approved on August 24, 2026.

Focused automated evidence covers parsing and semantic replay, normalized
content identifiers, multi-game input, duplicate handling, established phase-
checkpoint derivation, invalid and nonstandard-position rejection, independent
document persistence, deletion, relaunch loading, and local-to-private-iCloud
promotion. Focused Mac and representative iPhone builds also compile the live
import, Library, and Practice integration. This is intentionally not the Step
25 complete cross-platform gate.

The August 24 hands-on refinement pass additionally passed a Debug iOS
Simulator build, a Release arm64 Mac build, and all eight focused
`ImportedGameLibraryTests`. Inspection of the Release Mac executable confirmed
that the exact design-browser toolbar label and paintbrush symbol are absent.
These focused checks cover compilation and import persistence behavior; the
initial mobile sheet height, debounced search feel, top-of-list Import action,
and final Release presentation remain part of the hands-on review below.

The subsequent Debug fixture refresh passed an arm64 Mac build and two focused
iPhone 17 Pro UI tests. `testDesignStateBrowserListsAllThirtyFiveFixtures`
verified the complete searchable catalog and
`testDirectSupportingFixtureLaunches` directly opened the ready, imported-with-
duplicate, all-duplicate, and validation-error Import PGN presentations. The
user approved the mobile sheet height, debounced search, and Import action
placement refinements; hands-on Release verification of the compiled-out brush
remains deferred to the later Release gate.

The explicit-import staging refinement subsequently passed arm64 Mac and
representative iPad Pro Debug builds plus 10 focused iPhone 17 Pro tests: all
eight `ImportedGameLibraryTests` and the two Library/Import design-surface UI
tests. File-picker selection, editor clearing, retained failure text, and
staging cancellation remain concise hands-on checks because XCTest does not
drive the platform document picker in this focused pass.
The follow-up stable editor height and platform-adaptive dismissal refinement
passed incremental arm64 Mac and iPad Pro Debug builds plus the direct iPhone
17 Pro Import PGN fixture UI test. iPhone and iPad use a checkmark; Mac uses
`Done` in the sheet's lower-right action area.

Review with the Full Game Library unlocked:

1. Open Library and confirm `All`, `Included`, and `Imported` scopes work. Use
   both the Library Import button and the platform Import PGN command.
2. Choose a valid `.pgn` file and confirm its contents populate the PGN editor
   without adding a Library game. Select `Import`, confirm the success message,
   confirm the editor clears while the sheet remains open, and then stage a
   second game. Repeat with pasted text. Confirm private player/source metadata
   in Game Info and immediate placement in the Imported scope. Use the close
   checkmark with staged but unimported text and confirm no game is added.
3. Import the same game again and confirm it is reported as a duplicate rather
   than added twice. Import a `.pgn` file containing multiple games and confirm
   each unique valid game appears.
4. Try malformed PGN, an illegal mainline, an empty game, and a setup/FEN game.
   Confirm none are saved, the sheet gives a concise explanation, and the
   editor retains the failed text for inspection or correction.
5. From an imported Game Info screen, run both `Practice This Game` and
   `Customize…`. Confirm an incompatible remembered phase or length is adjusted
   to a valid setup for that game.
6. Relaunch, then confirm the imported games remain. On another signed-in
   device, allow private iCloud synchronization to complete, return the app to
   the foreground, and confirm the same games appear.
7. Reset Statistics and confirm imported games remain. Delete one imported game,
   confirm the prompt, and verify its removal locally and eventually on the
   other signed-in device without affecting included games or purchase access.

The user completed hands-on review on August 24, 2026 and accepted the paid
paste/file import workflow, explicit staging and Import action, duplicate and
validation feedback, persistent imported Library integration, fixed scrolling
editor, and platform-adaptive dismissal controls. The intentionally deferred
manual Release check for the compiled-out design brush remains part of the
later release gate rather than a Step 23 blocker.

## Step 24 Accessibility Evidence

Status: Implementation and focused automated validation complete; final
hands-on review pending.

Focused iPhone and iPad UI runs cover system accessibility audits of the core
browsing and training surfaces, Accessibility 3 layouts, Light and Dark Mode,
Increase Contrast, Reduce Transparency, Reduce Motion, fixed portrait and
landscape training geometry, touch-only and physical-keyboard answer paths,
and the announced longer VoiceOver success dwell. Focused Mac checks cover
large-text surfaces, physical-keyboard and keypad transitions, fixed-stage
geometry, single-window Settings, and the same success dwell.

The final focused results were:

- iPhone 17 Pro simulator, iOS 26.5: 14 of 14 selected accessibility and
  interaction UI tests passed
- iPad Pro 13-inch (M5) simulator, iPadOS 26.5: four of four serial system-
  audit cases and three of three Accessibility 3/live-training cases passed
- arm64 Mac: five of five deterministic UI cases passed; the five system-
  audit-only cases were explicit skips for the platform limitation below

An additional August 27 physical-iPhone regression passed the focused
`testReadAndPlayBoardExposesIndividualVoiceOverSquareControls` case, and the
shared `SwiftChessTools` package passed all 319 tests after the board hit-testing
fix. The user then enabled real VoiceOver on that iPhone, confirmed direct touch
announced pieces and squares, made repeated source-to-destination moves with
double-tap activation, and completed a full three-round Read & Play exercise.
This passes the hands-on VoiceOver board-move item; the remaining appearance,
motion, keyboard/switch, pointer, and hit-target checklist items remain open.

On August 28, a focused follow-up fixed intermittent Watch & Write success
speech and the internal `Design state` marker heard in an ordinary Debug build.
The iPhone 17 Pro simulator passed four of four selected checks: keypad and
multiple-choice VoiceOver success dwell, ordinary-launch marker exclusion, and
explicit fixture-marker retention. The arm64 Mac target also rebuilt
successfully. The user then confirmed on a physical iPhone that both correct-
answer paths speak `Correct`, Session Summary receives useful focus, and the
internal marker is not announced during an ordinary launch.

A second August 28 follow-up gives every intentionally visible SAN fragment
character-spelling and punctuation speech attributes. Watch & Write automatic
and replayed moves now publish a physical piece/source/destination narration
without exposing the hidden SAN, and the resulting read-only board retains its
individual square nodes. Five narrator unit cases passed on arm64 Mac, the same
five cases plus the end-to-end playback/replay UI case passed on iPhone 17 Pro,
and that UI case passed on iPad Pro 13-inch (M5). The UI case verifies the
physical narration value, changed source/destination square contents, and a
new equivalent narration event from Replay Move. UI automation cannot hear
synthesized speech or judge character-by-character pronunciation. The user then
confirmed both audible behaviors during the physical-iPhone VoiceOver review.

The same August 28 review then found that a newly actionable Read & Play
exercise could leave VoiceOver on Reveal Move. The response panel now waits for
the new prompt hierarchy and explicitly focuses the character-spelled `Move the
piece to …` instruction for each exercise. The focused iPhone Read & Play board
regression passed with the expected instruction semantics and complete source-
to-destination interaction, and the shared arm64 Mac app rebuilt successfully.
XCTest cannot prove the audible VoiceOver focus destination; the user confirmed
on the physical iPhone that each new instruction is spoken before Reveal Move
and that the complete board workflow remains functional.

The August 28 landscape-iPad review also found that the longer Mixed direction
description lowered its symbol and selection indicator relative to the other
two choices. Direction cards now anchor both controls to their title row. The
focused iPad Pro 13-inch configuration regression passed its portrait,
landscape, and Accessibility 3 layouts after the change. The user then
confirmed the corrected alignment on the physical landscape iPad Pro and signed
off on the iPad VoiceOver verification. The user subsequently completed and
approved a Mac VoiceOver smoke test, closing hands-on VoiceOver review across
iPhone, iPad, and Mac.

On August 29, the user approved Light and Dark Mode on iPhone, iPad, and Mac,
approved physical-iPhone and physical-iPad Pro accessibility text-size reviews,
and approved a short practice session with Reduce Motion enabled. The Mac
system Text Size preference changed the system-owned sidebar but not most
app-owned content. That is expected because the preference does not
automatically resize this app's SwiftUI-owned content; the passing injected Mac
large-text fixture remains the app-content layout evidence. The same hands-on
review approved Increase Contrast and Reduce Transparency on all three
platforms, including color-independent selection and result states, and
approved iPhone/iPad touch targets and orientation behavior.

Full Keyboard Access passed on Mac. On the current physical iPad, it traverses
the rest of the app but skips the complete fixed response bar: SAN answer,
keypad toggle, Replay Move, and Reveal Move. Multiple attempted SwiftUI focus
corrections passed simulator structure checks but did not change the physical-
device behavior. Those experimental code and test changes were therefore
removed from `main`, preserving the established SAN typing and app-keypad
implementation. The exact unverified experiment remains available at
`branch/ipad-full-keyboard-access-tab-order-experiment-2026-08-30` commit
`6f51fec` for retesting on a future iPadOS release. Physical-iPad response-bar
Tab traversal is an accepted deferred limitation.

The clean rollback received focused automated coverage on August 30. Three
iPad Pro 13-inch (M5) simulator cases passed: the established physical-keyboard
buffer/keypad transition, the touch-only app-keypad path, and the live-training
accessibility audit. The result is
`.build/xcode-step24-rollback-ipad/Logs/Test/Test-ChessNotationFluency-2026.08.30_09-16-29--0400.xcresult`.
On arm64 Mac, the physical-keyboard buffer/keypad transition passed in the
combined run. The wide-stage case initially failed before reaching Home, then
passed when rerun alone; no app-behavior assertion failed. Its passing rerun is
`.build/xcode-step24-rollback-mac/Logs/Test/Test-ChessNotationFluency-2026.08.30_09-21-36--0400.xcresult`.
The user then completed the physical rollback sanity pass on August 30: iPad
hardware-keyboard SAN entry and Return, keypad toggling with partial-answer
preservation, touch-only keypad entry, and the equivalent Mac keyboard/keypad
flow all passed. The rollback is therefore accepted; only the separately
documented iPad Full Keyboard Access Tab limitation remains deferred.
The final pointer/hover review also passed on physical iPad and Mac. iPad showed
its standard hover feedback, while Mac controls behaved according to native
platform conventions without requiring universal hover animation or implying
unavailable actions. The user accepted the complete Step 24 hands-on checklist
on August 30, 2026.

The iPad system audits intentionally run serially. XCTest can retain a stale
selected-row width for native `NavigationSplitView` sidebar labels when these
appearance-mutating audits share a worker. The audit handler identifies those
system rows by their stable content-column boundary while continuing to audit
the app-owned page headings and content.

XCTest's macOS SwiftUI accessibility audit reports platform false positives
for system-owned hierarchy nodes, including unknown roles, missing descriptions,
and parent/child mismatches. The five system-audit-only Mac cases are explicit
skips rather than ignored failures. Mac VoiceOver, appearance, contrast, and
Full Keyboard Access now have hands-on approval. Physical-iPad response-bar
keyboard navigation is deferred and accepted as a known limitation.

Use `Step24AccessibilityChecklist.md` for the complete three-platform review.
The user accepted that checklist on August 30, 2026, completing Step 24. Step 25
now owns the complete cross-platform automated gate.

## Exhaustive Catalog Audit Policy

The bundled-catalog distractor audit loads all 5,000 games and generates answer
choices for every move. It verifies that each position produces three or four
unique choices, contains the canonical SAN exactly once, and identifies that
answer at the recorded correct index. This check is valuable release evidence:
the first Step 25 run exposed a real lowercase b-file capture/promotion parsing
defect that focused fixtures had missed.

The audited SAN and distractor code is platform independent. The complete gate
therefore runs this expensive audit exactly once in the native macOS unit stage.
The same test intentionally skips in the iPhone unit stage instead of repeating
roughly the same hour of computation. Focused SAN edge cases, representative
catalog replay, and platform-specific integration and UI tests continue to run
on their normal destinations.

For future full gates, the preferred operator workflow is to have the user run
the exhaustive audit in an iTerm window while the assistant continues other
work or returns later to inspect the result. From the repository root, run:

```sh
xcodebuild \
  -project ChessNotationFluency.xcodeproj \
  -scheme ChessNotationFluency \
  -configuration Debug \
  -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath .build/xcode-manual-catalog-audit \
  -clonedSourcePackagesDirPath .build/xcode-manual-catalog-audit/SourcePackages \
  -only-testing:ChessNotationFluencyTests/SANFeatureAndDistractorTests/testEveryBundledMoveProducesThreeOrFourUniqueChoices \
  CODE_SIGNING_ALLOWED=NO \
  test
```

The assistant must inspect the resulting `.xcresult` and confirm the exact test
passed against the same source revision before excluding it from the remaining
gate. After that verification, run the normal gate with
`SKIP_EXHAUSTIVE_MAC_AUDIT=1 Scripts/validate.sh`; this skips only that named
Mac test. Without the environment variable, `Scripts/validate.sh` retains its
self-contained behavior and runs the exhaustive audit itself.

Retain the exhaustive macOS audit after any shipping-catalog, canonical-SAN, or
distractor-generator change and for the final release gate. Do not require a
second exhaustive pass on iPhone or iPad unless the audited implementation later
acquires genuine platform-specific behavior.

Step 25 completed under this policy on August 31, 2026. The preserved Mac audit
passed, and a focused iOS run confirmed the duplicate platform invocation now
skips immediately as intended.

For the version 1.0 build 2 gate on September 17, 2026, the user-operated audit
passed in 48 minutes 34 seconds. The remaining Mac suite then passed 125 of 125
tests, for 126 total passing Mac unit tests. Both Xcode 27 Release products built
for iOS Simulator and arm64 Mac, and direct bundle inspection passed for the
embedded app-owned frameworks, shipped catalog resources, icons, generated
Debug build identities, Mac framework runpaths, StoreKit-fixture exclusion,
Debug-design-fixture exclusion, and version `1.0 (2)` identity.

## Debug Design Fixtures

Every approved fixture remains available through the paintbrush design browser
or the Debug launch contract:

```text
-designState <raw-identifier>
-designColorScheme system|light|dark
-designDynamicType xxxlarge|xxxl|accessibility3
-designContrastIncreased
-designReduceTransparency
-designReduceMotion
```

See `DesignSystem.md` for the exact 35-state catalog. These compatibility
arguments also remain available:

- `-prototypeOnboarding`
- `-prototypePractice`
- `-prototypeTraining`
- `-prototypeSummary`

For example, launch the focused training fixture on an iPhone simulator with:

```sh
xcrun simctl launch --terminate-running-process <iPhone-UDID> \
  com.trickfest.ChessNotationFluency -prototypeTraining
```

Follow `DesignReview.md` for the approved visual baseline, full scenario
inventory, adaptive layout matrix, appearance/accessibility review, and sign-off
record.

These are visual fixtures. Do not interpret their fixed statistics, prefilled
answer, game metadata, or button transitions as proof of scoring, SAN grading,
PGN loading, persistence, iCloud access, or physical-keyboard detection. Only
an ordinary launch exercises the integrated Step 15 learning path.

The Steps 5 and 6 visual baseline remains automatically exercised on a large
iPhone, a compact iPhone in portrait and landscape, and a representative
full-screen iPad in portrait and landscape. Representative Mac default and
minimum windows, Light/Dark presentations, and fixture appearance presets were
also inspected during implementation. Step 7 design approval is complete; its
broader iPad multitasking, Mac resize, system accessibility, VoiceOver, focus,
pointer, and aesthetic matrix remains useful for regression review.

## Application Icon Checks

The required gate compiles the shared
`ChessNotationFluencyApp/AppIcon.icon` document and checks these representative
outputs:

- iPhone: `AppIcon60x60@2x.png` and primary icon name `AppIcon`
- iPad: `AppIcon76x76@2x~ipad.png` and primary icon name `AppIcon`
- Mac: `AppIcon.icns`, `Assets.car`, and bundle icon name `AppIcon`

Those checks prove that the icon is attached to each built application bundle.
They do not replace a visual inspection of the installed icon at small sizes or
in the system's Default, Dark, Clear, and Tinted appearances.

The Phase 2, Step 3 baseline passed its scaffold gate on August 11, 2026, using
Xcode 26.6, iOS 26.5 simulators, and an arm64 Mac running macOS 26.5.2. The
current Steps 8–15 evidence is recorded above and in the implementation plan.

## Repository And Remote Integrity

Before committing, pushing, or publishing a candidate, also run:

```sh
git diff --check
git status --short --branch
git remote -v
git rev-parse HEAD
git rev-parse origin/main
gh repo view Trickfest/ChessNotationFluency \
  --json nameWithOwner,visibility,url,defaultBranchRef
```

The published baseline is valid when:

- `origin` is `git@github.com:Trickfest/ChessNotationFluency.git`
- GitHub reports `PRIVATE` visibility
- the default branch is `main`
- local `HEAD` equals `origin/main`
- the worktree is clean
