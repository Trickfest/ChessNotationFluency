# Validation

Start with the [contributor quick start](../README.md#quick-start) for an
unsigned simulator build and focused tests. Run the full gate below for product
changes that need broader verification and for release candidates.

Open [ChessNotationFluency.xcworkspace](../ChessNotationFluency.xcworkspace)
and build **ChessNotationFluency** to review the real app. The separate
[Play & Record host](PlayAndRecord.md#local-validation) exercises shared
code with synthetic games, not the product navigation, Library or iCloud.
Both schemes use the same local SwiftChessTools checkout and the same two
remote engine pins. Do not add model weights or raw tablebases to this repo.

## Fresh checkout verification

Follow the [quick start](../README.md#quick-start) in a separate directory.
From the CNF checkout, check the app revision, local sibling, engine pins
and [endgame data](../BundledContent/README.md):

```sh
git rev-parse HEAD
git -C ../SwiftChessTools rev-parse HEAD
cat ChessNotationFluency.xcworkspace/xcshareddata/swiftpm/Package.resolved
bash Scripts/prepare-syzygy.sh --verify
```

Use new DerivedData and `-onlyUsePackageVersionsFromResolvedFile` for
candidate builds. Compare the resolved revisions against the
[engine inputs](PlayAndRecordArchitecture.md#build-and-platform-boundaries).
Run `bash Scripts/verify-play-bundle.sh path/to/ChessNotationFluency.app`
on each built product. For a release candidate, use the [native workspace
and stricter product checks](AppleRuntime.md) instead. Keep DerivedData
separate from normal builds. Distribution is separate from local verification.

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

`STOP_AFTER_COMPACT_IOS=1` explicitly ends a partial run at the iPhone
checkpoint. A successful checkpoint is **not** a complete validation pass.
Use it to overlap an explicitly authorized standalone catalog audit with
iPhone tests; inspect both results before resuming. The final bundle checks
require the original derived products to still be present.

`SKIP_PRIMARY_IOS=1` is reserved for resuming a gate after the primary iPhone
suite and isolated accessibility audits already passed against the same source
revision. Never use it for a fresh or changed release candidate.
`SKIP_COMPACT_IOS=1` has the same restriction for a completed compact-iPhone
phase; a repaired failing case must pass by itself before that checkpoint is
used.

Retain each attempt's result bundle and identify the focused rerun that resolves
each failure; never relabel an originally failed bundle as passing. Checkpoint
reuse requires unchanged product/dependency sources. Document any test-only
repairs separately. Do not edit `Scripts/validate.sh` while it is running;
finish or stop the current phase first, syntax-check the updated script, and
resume only from a verified completed checkpoint.

The script performs:

- a preflight check that the shared scheme and project do not reference a
  StoreKit test configuration
- source checks that iPhone/iPad retain the private iCloud entitlement set,
  Mac adds App Sandbox plus read/write user-selected file access, and Xcode
  routes each platform to the intended entitlement file
- serial shared game tests in the isolated Mac host, including storage,
  reply, evaluation and lifecycle behavior with both bundled models
- iPhone unit tests plus the complete design-fixture and functional UI suites
- ordinary-mode coverage for access to the full catalog and PGN import on a
  fresh local profile, and the included-game count without purchase controls
- live-training and supporting-surface system accessibility audits, each in a
  separate fresh, serial XCTest invocation, avoiding stale auditor state after
  the long primary UI suite
- compact-iPhone portrait and landscape fixed-stage, adaptive Practice,
  immediately available multiple-choice answers, touch-only keypad, move-strip
  and recovery controls, plus both 50-move recording repairs, large text,
  and rotation with an unfinished move in the keyboard field
- representative iPad fixed-stage, portrait and landscape actual-pane layout,
  adaptive Practice, move-strip, keypad, recovery-control, and regular-width
  Library navigation/column UI tests. Check that Home and About show the
  same development build when opening Settings from the iPad sidebar
- live correct-answer automatic advancement plus touch-only app-keypad,
  injected external-keyboard visibility/shared-buffer policy, and simultaneous
  physical typing with keypad-visible character filtering and Return submission.
  On iPad, also exercise rapid typing across exercise changes and keypad clears
- Mac unit tests while building the Mac application
- when `RUN_MAC_UI_TESTS=1`, representative Mac training-stage, simultaneous
  physical-keyboard/keypad input, Library column changes with a marked
  recording and the full catalog, and single-window sidebar-to-Settings UI tests
- integrated Play & Record UI tests (real Otter, Arasan scoring, opening
  identification, position review, takeback, recording, recovery, correction
  and duplicate-safe Library copy) on iPhone and iPad, compact Otter and
  long-variation checks, and optional Mac tests
- arm64 iOS Simulator and arm64 Mac Release builds
- [bundle checks](../Scripts/verify-play-bundle.sh) for both engine model
  digests, 80 tablebase files and manifest, opening index, notices, privacy
  declarations, native runtime and one shared ChessCore framework identity;
  request `ARCHS=arm64` for a generic simulator Release build, not Intel.
  Use `generic/platform=iOS` separately for a device Release check
- embedded `ChessNotationFluencyCore` framework checks for iOS and macOS
- a Mac runtime-search-path check for the embedded framework
- generated Icon Composer resources and bundle declarations for iPhone, iPad,
  and Mac
- generated Debug build-identity resources for iPhone, iPad, and Mac
- Release catalog resources inside the embedded core frameworks, absence of
  StoreKit test configurations anywhere in either Release app, and absence of
  the Debug-only design fixture from the compiled Release executables

All generated output stays under ignored `.build/xcode-validation`.
Use `bash Scripts/verify-products.sh` to inspect those built products again.
It does not compile the app, run tests, or certify stale build products.

If SwiftPM reports a conflicting `swiftchesstools` identity, close the
standalone project and open the workspace. Check resolution with:

```sh
xcodebuild -resolvePackageDependencies -workspace ChessNotationFluency.xcworkspace \
  -scheme ChessNotationFluency -onlyUsePackageVersionsFromResolvedFile
```

Expect one SwiftChessTools at `../SwiftChessTools` and the pinned remote
OtterEmbedded and ArasanEmbedded. The local package overrides Otter’s
SwiftChessTools dependency.
The bundle checks confirm the app and core load the same ChessCore framework.

The Mac unit-test build disables code signing so that part of the source gate
does not depend on interactive access to a developer certificate. Optional Mac
UI automation retains the project's normal signing settings for its app and
test runner; it may require authorization. Distribution signing and
release-candidate validation remain separate release checks.

For evaluator or search-budget changes, repeat the
[position comparison](Evaluation.md) separately from the practice audit.
Keep the reference engine outside the application. The study measures
practical agreement, not an exact numeric regression target.

## Accessibility Limitations

The physical-iPad Full Keyboard Access Tab-order limitation is known; ordinary
external-keyboard SAN entry remains part of regression review. System
accessibility audits have reported unlocalized live-training contrast,
text-clipping, and hit-area findings. Inspect any current failure and check
the affected surfaces directly, especially large text in folded and unfolded
layouts. Visual review is useful evidence, but does not make a failed automated
audit pass. Record accepted exceptions separately from test results and do
not disable checks to obtain a pass.

For intermittent live-training contrast reports that name only
`SwiftUI.AccessibilityNode`, save the original result and screenshot.
The live test checks contrast first, then all other audit types, because
the combined audit can lose the element identifying a decorative coordinate.
Treat unlocalized findings as failures; do not ignore them on that assumption.
Compare the same position, appearance and simulator runtime with the previous
build. Inspect the board, coordinate gutters, answer controls and toolbar.
A pass on a different simulator does not identify the element or resolve
the failure. Keep a focused rerun separate from the full UI suite.

To isolate this, run a contrast-only audit of Board to SAN in light
appearance with **Board Coordinates → Outside** and retain the element
screenshot, label and frame. On the iPhone 18 Pro simulator (iOS 27.2),
both Debug and Release have flagged the small `c` below the board. Compare
with **Hidden**, then restore **Outside** and try dark appearance and
Increase Contrast separately. Check legibility at normal viewing distance
on a phone. Don't assume every unnamed finding is a coordinate label.

On the 11-inch iPad Pro (M5) simulator, the additional Home system audit
has flagged contrast on the **Progress** and **Settings** sidebar rows.
The captured light appearance showed dark text and icons on a pale
background. Compare those rows on hardware in light and dark appearances
and with Increase Contrast. Keep the audit enabled; a screenshot alone
doesn't establish the cause or rule out a problem during transitions.

## Adaptive And Fold-Aware Layout Checks

For future fold-layout changes, run `TrainingStageLayoutTests` plus functional
`testLibrarySearchSurvivesNavigationAndRotation`,
`testPartialSANSurvivesRotationBetweenTrainingCompositions`, and
`testQuickPracticeKeypadCorrectionAndThreeMoveSummary` on the relevant
destinations. Run simulator UI tests serially (`-parallel-testing-enabled NO`)
so orientation and fold state do not compete between test runners.

Review the following in Device Hub's Duo simulator, and on physical hardware
when available:

1. With the sidebar visible, search Library. Hide and restore the sidebar;
   verify there is still one usable search field with the same query and
   results. Choose a scope/game, then close, open, rotate, and resize
   the app pane. Query, scope, selection, and Game Info intent should survive;
   Back should return to the filtered list. Short panes may need list scrolling.
2. Start Mixed practice and fold/rotate with a partly entered SAN answer or a
   selected board piece. Preserve the board, answer, current exercise, and
   attempt counts; geometry changes alone must never submit an answer.
3. In closed portrait, check the four-row keypad and its Special menu. In a
   narrow book response region, check the six-column keypad. Exercise castling,
   promotion, Delete, Clear, and Check without shrinking touch targets.
4. In book/tabletop poses, keep the whole board and move strip on one side of
   the crease and answers on the other, including the system clearance margins.
   Check large text and the deliberate scrolling Answer-page fallback.
5. Open a dedicated Answer page in a constrained pose, then unfold into a
   combined stage. The cover should dismiss without losing or submitting SAN.
   Check replay, Game Info, pause/resume, and an accurate completed summary.
6. Recheck flat open, Split View, ordinary iPhone/iPad orientations, Mac window
   resizing/keyboard entry, appearance, and VoiceOver. Simulator pose changes
   are not a substitute for physical folding/hand-placement/usability review.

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
Use that ordinary launch for the physical-device regression review below.

## Physical-Device And Accessibility Review

Use ordinary Xcode builds on iPhone, iPad, and Mac, including an iPad hardware
keyboard when available.

1. Start Board to SAN, SAN to Board, and Mixed practice. Verify legal attempts,
   canonical corrections, multiple-choice visibility, replay, Show Answer/
   Show Move, pause/resume, automatic advancement, and the completed summary.
2. With the SAN keypad shown, mix physical typing and keypad taps in one
   answer. Check Delete, Clear, Return, next-prompt focus, and unsupported
   characters. Hide/show the keypad with a partial answer and preserve the
   buffer and board geometry. On Mac, check that typing after a toggle inserts
   at the existing caret, both at the end of the answer and in the middle.
   Detach the iPad keyboard to check touch-only input.
3. Exercise remembered configuration, Library selection, personal PGN import
   and deletion, and Progress. On an isolated fresh profile, confirm the
   Included scope contains 5,000 games and Import PGN is available. Search and
   practice with a game outside the original two starter games. Check that
   Library and Settings no longer offer purchase or restore actions.
4. Quit/relaunch and test same-account sequential iCloud synchronization and
   offline practice followed by reconnection. Protect the user's profile;
   destructive resets, sign-out, and account changes need separate approval.
5. Review compact-phone portrait/landscape, iPad portrait/landscape and
   multitasking widths, and normal/minimum Mac windows. Check readable content,
   stable training geometry, reachable controls, and no clipped primary actions.
6. Check Light/Dark appearance, larger text, Increase Contrast, Reduce
   Transparency, Reduce Motion, VoiceOver labels/focus, touch targets, Mac
   keyboard commands, and pointer/hover. Debug appearance presets supplement
   rather than replace real operating-system settings.

Record the candidate revision, destination and runtime, specific failing check,
and result of any focused rerun. Keep manual acceptance separate from
automated results.

## Play & Record product review

Use the **ChessNotationFluency** scheme, not the isolated host.
Use disposable games; one local slot is shared by both modes. No separate
download or engine service should be necessary. Do not send hardware logs
or personal games to a public issue.

For a focused engine check on iPhone, iPad or Mac, run
`PlayAndRecordProductTests/testBlackReceivesOpeningAndCanRequestArasanScore`.
It starts a disposable game through Home, waits for Otter to open and
checks that **Evaluate** produces an Arasan score without advancing the
turn. When checking paths, repeat with a copy of the built app whose
filename contains consecutive spaces. Confirm the installed bundle name
and the network digest. Changing the display name alone does not exercise
the file loader.

1. **iPhone / first offline launch:** Play White on a real board. Enter
   `e4`, play Otter's reply, try Speak, Repeat, Verify Position and Take Back.
   Check that SAN stays editable after illegal input. Background the app
   during a reply; resume once. Force-quit after a saved reply and check that
   it doesn't change. Try Take Back both during and after a reply. Enter a
   different legal move; no stale reply, speech or score should appear.
   Check for heat, memory pressure and load time.
2. **iPad / keyboard:** Play Black. Check the opening reply, type and submit
   a move, hide the keypad and relaunch. Resume with the keyboard attached:
   the keypad should stay hidden. Detach the keyboard for touch entry, then
   reconnect and show the keypad again. Rotate and resize. Change strength, try On Demand
   and Live, then Off. A positive score favors White; no suggested move.
   Correct an earlier move. End the game and try the opposite color.
3. **Mac / export:** Record both sides. Alternate notation and board entry.
   Check Undo/Redo and the recording editor below. Try `f3 e5 g4 Qh4` in
   Relaxed (Strict needs `Qh4#`). Export, inspect the PGN for `0-1`, and
   reopen it. Cancel the Save panel once. Check Save to Library twice and
   verify exactly one copy. Avoid copying private games into a test account.
4. **Otter options:** In a fresh setup, expand Advanced Options. Your rating
   should follow Otter’s and Move variety should be Balanced. Turn matching off,
   change your rating and choose Consistent. Start a game and wait for your
   turn. In Game Options, change to Adventurous, then Cancel and check the original
   choice. Repeat with Done. Enable Speak Otter’s moves, choose Strict and
   On Demand. Pause and relaunch; check both New Game and Resume. Record a
   Game should have no Otter controls and its own notation and entry defaults.
   Random should stay selected for future games even after a rematch.
5. **Openings:** Record `e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3 a6`. Check
   Sicilian Defense · B20 at move one and Najdorf · B90 at move five. Check
   the full name in Verify Position. Step backward, undo/redo and replace
   Black’s first move with `e5` using More → Replace From Here.
   Expect C20, including in the exported PGN.
   On a narrow screen, record `c4 f5 e4` in a new game. The scoresheet
   should keep A10 and the keypad visible, even if it shortens the name.
   Verify Position should show “English Opening: Anglo-Dutch Defense,
   Hickmann Gambit” in full.
   Run `OpeningTests` for transpositions and `TablebaseTests` for real root
   outcomes, all four promotions, the halfmove clock and safe fallback.
6. **Saved games and orientation:** Record a move, switch to Board, flip
   to Black and enter a move. Undo/Redo, change entry, correct a move,
   pause, Save & Exit and relaunch. Check the same moves and orientation.
   Cancel New Game, cancel replacement and cancel Abandon Game. Resume
   must still show the original. Confirm a replacement and verify a new,
   unflipped game; abandon it and relaunch to check the slot stays empty.
   In Otter's Verify Position, flip, step back and return to live play;
   check the same side, turn and draft. No extra reply should be made.
   For an upgrade, save a flipped recording and custom ratings in an
   isolated 2.1 profile. Install 2.2 in place and verify Resume, ratings,
   orientation and moves. Correct a move, add a mark, save and relaunch.
   Check the corrected moves and mark. Also check a 2.0 save for players
   who skipped 2.1.
7. **Cross-check:** On each platform, review the result, resume and
   replacement flows, layout and keyboard access. Check VoiceOver for one
   spoken reply, offline Settings → Acknowledgements → Licenses & Source,
   and a short ordinary practice session. Scoresheet play must not change
   Progress. Only a confirmed Library copy can sync; continue with the
   [two-device check](#two-device-icloud-check) before release.
   In **Licenses & Source**, verify that the development build shows
   “Development build — no corresponding release tag” and omits the
   source link. For a tagged release, update the license UI test, open
   **Source for this build** while signed out of GitHub and verify that
   the tag points to the archived commit.

### Recording editor

Run `RecordingDraftTests`, `ControllerTests`, `SheetTests`, `OpeningTests`
and `StoreTests` serially in the isolated host. Run `ImportedGameLibraryTests`
in CNF. In `PlayAndRecordProductTests`, the long synthetic recording uses
a disposable functional-test directory. Its initial line is validated and
saved only when that slot is empty. Relaunch must use the saved file. Debug
design previews cannot substitute for these checks.

The recording tests exercise the same keyboard availability as Practice.
Use the functional keyboard overrides to cover both the touch keypad and
the focused hardware field. At accessibility text sizes, verify that
neither move cell overlaps Verify Position. Scroll from the conflict
explanation to the blocked move while Fix remains reachable. Keep a separate
simulator check at 375 × 667 points when changing how the scoresheet fits.
With a 50-move result open, increase the system text size from default to
the largest accessibility size and back. Repeat after jumping to 25.
Verify the list stays responsive, both cells of the selected row stay
reachable, and the range never overlaps the 44-point Go to Move target.
Test rotation with large text too.

1. Enter `e4 e5 Nc3 Nc6 Bb5 a6 Ba4 Nf6`. The recorder rejects `O-O`.
   Tap 2.Nc3, select Correct and change it to Nf3. Both modes must preview
   the same position after 2.Nf3. All five later half-moves survive. Save,
   enter `O-O Be7 Re1 b5 Bb3 d6`, agree a draw and check C88. Reverse
   the correction. Expect a blocked castle, five waiting moves and no Save.
   Check Fix, Revisit, Undo Edit and discard separately.
2. Delete 3…a6. Check the empty Black cell before 4.Ba4. Reinsert a6 and
   expect Done. Try Replace From Here separately. Check the range and
   number of lost moves, marks, result and redo before confirming.
3. On a compact phone check the 19-to-20 row boundary and the 50-move
   tests in both appearances. Jump to 25. Changing h3 to h4 keeps
   51 later half-moves. Changing it to g3 blocks 45.g3 with 11 waiting.
   Confirm the original or repaired game after relaunch. Repeat with
   larger text, a flipped board, tap and drag, the hardware keyboard,
   rotation, iPad columns and a narrow Mac window. Try the number grid
   beyond 100 rows. Check the hint on distinct games 1 through 4.
4. Add, change, remove and undo a mark. Verify annotation undo leaves
   moves, live text, result and redo intact. Repeat inside a draft and
   cancel. Check interrupted saves, retry, stale writes and explicit
   reload. Termination during an unconfirmed edit restores the saved game.
5. Mark 3.Bb5 with `!?`. On a disposable game compare Copy PGN, Export
   PGN and a Library copy. Expect `3. Bb5 $5 a6`, C88 and the draw.
   Repeating the copy deduplicates it. Changing a mark produces a separate
   copy. Practice still grades `Bb5`. Verify no system clipboard read,
   engine work or Progress entry during recording. On Mac, open Imported
   games in a narrow window, widen it and narrow it again. Verify the
   marked game's copy still opens. With the full Library visible, the
   selected game must remain open when the list becomes a single pane.

The isolated PGN test captures the text passed to the clipboard writer
and compares it byte for byte with the exported file and Library input.
It uses a disposable directory with Unicode and repeated spaces. The iOS
test also exercises the system write and checks its completion message.

## Exhaustive Catalog Audit Policy

The bundled-catalog distractor audit loads all 5,000 games and generates answer
choices for every move. It verifies that each position produces three or four
unique choices, contains the canonical SAN exactly once, and identifies that
answer at the recorded correct index. This is required catalog-level release evidence beyond focused fixtures.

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
  -workspace "${CNF_NATIVE_WORKSPACE:-ChessNotationFluency.xcworkspace}" \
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

See `DesignSystem.md` for the exact 39-state catalog. These compatibility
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

Use the [design system](DesignSystem.md) for the scenario inventory and layout
contract, and the [physical-device and accessibility review](#physical-device-and-accessibility-review)
for hands-on regression.

These are visual fixtures. Do not interpret their fixed statistics, prefilled
answer, game metadata, or button transitions as proof of scoring, SAN grading,
PGN loading, persistence, iCloud access, or physical-keyboard detection. Only
an ordinary launch exercises the integrated learning path.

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

## Distribution Candidate Review

These checks belong to a separately authorized release, not ordinary docs work.

For an **engine-linked build**, complete the
[source, notices and channel checks](EngineLicensing.md#before-distributing-an-engine-linked-build)
before uploading to TestFlight or the App Store. These checks do not apply to
engine-free 1.x builds.

1. Confirm the intended version/build and exact source revision. Complete the
   applicable same-revision automated gate and physical-device acceptance.
2. Build signed iOS/iPadOS and Mac Release archives; inspect export products,
   shipped resources, icons, framework layout, runtime paths, privacy manifests,
   and Debug/StoreKit-fixture exclusion.
3. Confirm iOS/iPadOS private iCloud entitlements and Mac App Sandbox plus
   read/write user-selected PGN access. Inspect archive signing, not just project
   settings or unsigned simulator artifacts. Verify the app's
   [export compliance declaration](https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption)
   in each exported Info.plist. The current build sets
   `ITSAppUsesNonExemptEncryption` to false. It uses system SHA-256 for
   integrity checks and identifiers and relies on Apple for iCloud transport.
   Reassess the declaration when changing the app or its linked dependencies.
4. Install the intended candidate and review practice, persistence, imported
   games, and privacy/support links. Use isolated data to check upgrades from
   both previously locked and previously purchased installations. Confirm
   history, imports, and preferences are retained and both can use the entire
   catalog without StoreKit. Test offline with iCloud disabled or with usable
   downloaded data; do not treat an unresolvable cloud profile as a purchase
   problem. Protect real profiles; account changes and destructive exercises
   need approval.
5. With explicit upload authorization, verify App Store Connect processing and
   test the exact accepted TestFlight builds on iPhone, iPad, and Mac.
   For changes to profile saves or imported-game deletion, also run the
   two-device iCloud check below before submission.
6. Reconcile version-specific copy/media, App Privacy answers, and review notes
   with the candidate. Submission, account changes, and public release remain
   separate authorization boundaries.

Use a disposable simulator or separately identified capture app for release
media. Seed synthetic sessions and imports only; keep personal profiles,
production iCloud data, private notifications, and signing material out of
captures. Keep raw media, generated exports, and upload evidence in ignored
local storage, recording the revision and the provenance of the selected take.

### Two-Device iCloud Check

**Pending for the next release that includes the stale-save and imported-game
deletion fixes.** The automated tests simulate storage; they do not verify live
iCloud delivery. Use the release candidate on two physical devices signed into
the same iCloud account, with expendable data and approval before any reset.

1. Start practice on one device. Save more practice history on the other, let
   iCloud deliver it, then save from the first device. Verify both devices
   retain the new history after syncing. Repeat with Reset Statistics instead
   of adding history: once the reset reaches the first device, saving from its
   older session must not bring the cleared history back.
2. Import a disposable PGN and verify it appears on both devices. Go offline
   on one device, delete the imported game there, then reconnect and give iCloud
   time to sync. Relaunch both apps and verify that the game stays deleted.
   Explicitly reimport the PGN and verify it appears again.

### Legacy Purchase Retirement

Bundled games and PGN import are part of the app without a purchase. Removing
the purchase flow from source does not retire the legacy non-consumable in
App Store Connect. For a separately authorized retirement, verify the free
update is available on all supported platforms, follow
[Apple's current removal guidance](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-availability-for-in-app-purchases/),
and coordinate with Apple and the maintainer before changing availability.
Older versions may still rely on the original purchase flow; removing the
product first can leave them with a locked catalog and no purchase path.
Preserve the existing app, bundle identities, and purchase record.

## Repository And Remote Integrity

Before submitting changes, run:

```sh
git diff --check
git status --short --branch
git rev-parse HEAD
```

For an authorized release or publication, the maintainer also verifies the
intended remote, visible refs, exact revision, and repository visibility.
Contributor clones and forks do not need the official remote or signing
configuration. A Git revision or passing build does not establish release
availability. Use the results for the candidate under review rather than
treating historical release evidence as a fresh pass.
