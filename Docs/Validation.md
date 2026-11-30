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
  Mac adds App Sandbox plus read-only user-selected file access, and Xcode
  routes each platform to the intended entitlement file
- iPhone unit tests plus the complete design-fixture and functional UI suites
- ordinary-mode coverage for access to the full catalog and PGN import on a
  fresh local profile, and the included-game count without purchase controls
- live-training and supporting-surface system accessibility audits, each in a
  separate fresh, serial XCTest invocation, avoiding stale auditor state after
  the long primary UI suite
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

## Current Validation Notes

### Free Library (1.3.0 build 6)

On November 29, 2026, focused checks passed on the iPhone 18 Pro simulator
(22 unit and three UI tests) and the iPad Pro 13-inch (M5) simulator (two UI
tests). They verified the default catalog count, access to Game 5000,
successful PGN import retained across relaunch, and no purchase or restore
controls. The Mac unit run passed all 136 selected tests, explicitly excluding
the exhaustive catalog audit.

Unsigned iOS Simulator and Mac Release builds passed. Both report 1.3.0 (6),
contain the unchanged catalog and PGN pack, and neither links StoreKit directly
nor contains a StoreKit fixture. Evidence is under ignored
`.build/cnf-1.3.0-focused-*.xcresult`, `.build/cnf-free-mac-focused.xcresult`,
and `.build/cnf-free-release-*.log`. These are focused checks only.

The owner-run macOS exhaustive catalog audit passed on November 29, 2026
(one test, no failures or skips, 47 minutes). The result bundle
`.build/cnf-1.3.0-catalog-audit.xcresult` was independently inspected for
`testEveryBundledMoveProducesThreeOrFourUniqueChoices`. Its built catalog
manifest and PGN pack match the current sources byte for byte, and the build
used the unchanged local SwiftChessTools checkout at `7dae023`. This enables
the one-test skip for the remaining local gate.

The primary iPhone 18 Pro suite passed 192 tests with two intentional skips
(the Mac-only exhaustive audit and the regular-width Library test, which is
covered on iPad). All 12 compact iPhone 17e tests, 12 iPad Pro 13-inch (M5)
tests, and 136 Mac unit tests passed. The Mac suite did not rerun the
separately verified exhaustive audit. Both unsigned Release builds and the
framework, runpath, icon, catalog-resource, and Debug/StoreKit exclusion
checks passed. The isolated supporting-screen accessibility audit passed.

The full gate is not recorded as green. The isolated live-training accessibility
audit reported `Contrast failed for SwiftUI.AccessibilityNode` without
identifying a control on iOS 27.0, both initially and on retry. A same-simulator
run from the released 1.2.0 source (`9d7497e`) reproduced that failure.
A supplemental iPhone Duo audit on iOS 27.1 warned of possible
Dynamic Type clipping without naming the affected element; the 1.2.0 source
reproduced that warning as well. Neither audit finding is unique to the
free-library conversion, and neither is recorded as passing. Logs and results
are under ignored `.build/cnf-1.3.0-*.log`, `.build/cnf-1.3.0-*.xcresult`, and
`.build/cnf-1.2.0-*audit*.*`.

The focused follow-up reproduced visible clipping on the closed Duo's Answer
page at Accessibility 3 and 5 and on the open Duo at Accessibility 5: the
SAN readout and keypad glyphs were cut off, as was the move strip in the open
pose. With the fixed controls' text size bounded, the corresponding labels
rendered completely in all three checks, and an entered `e4` survived folding.
Light-mode screenshot samples measured approximately 6.9:1 for Pause and
Game Info (formerly 1.9:1) and 8.1:1 for the SAN placeholder (formerly 2.7:1).
Before/after captures and focused logs are under ignored `.build/cnf-a11y-local/`.
The iPhone move-strip redaction test, Duo partial-answer rotation test, and
all 22 Mac layout unit tests passed; the final Mac Debug build also passed.

Keep the automated results separate from the visual pass: the Duo audit still
emitted its unidentified text-clipping warning, and the iPhone follow-up
reported hit-area findings instead of the original contrast result. No audit
checks were disabled to get a pass. The owner accepted these remaining audit
findings as non-blocking for 1.3.0 after reviewing the focused changes and
results; this is a release exception, not a passing automated gate.

The November 29 in-place upgrade check passed on two isolated iPhone 18 Pro
simulators: a normally locked 1.2.0 (5) install and a 1.2.0 (5) install with
only the legacy Debug purchase decision overridden to seed a PGN. Both
used normal on-device profile storage. Installing the 1.3.0 (6) Release
candidate over them preserved each profile ID, three completed exercises,
one session, the remembered practice configuration, Dark appearance, and
Inside board coordinates. The imported game record matched byte for byte
and opened in the updated app. Both upgraded installs showed 5,000 games,
enabled import without purchase controls, and started practice from
Game 5000 using the bundled PGN pack. The before/install/after snapshots
and four passing Xcode results are under ignored `.build/cnf-in-place-upgrade/`.
No real purchase or iCloud account was used. Physical-device airplane-mode,
iCloud, and signed distribution checks remain separate.

### Simultaneous Hardware Keyboard and Keypad

The simultaneous physical-keyboard/SAN-keypad feature received hands-on approval
on Mac, iPad, and iPhone on October 3, 2026. Focused checks passed the Mac
Debug app/core build and all 11 input-state tests, plus 11 input-state tests and
four functional UI checks on the representative iPad simulator.

Mac UI automation is **not recorded as passing** for that focused check.
Unsigned runners failed before connecting; the normally signed retry ran but
all three selected tests stopped at the initial live-session marker after
Start Practice, before reaching keyboard assertions. The hierarchy remained
on Home, and the cause is unresolved. Evidence remains in ignored
`.build/item9-mac-ui-retry.xcresult`, `.build/item9-ipad-final.xcresult`,
and `.build/item9-mac-signed-ui.xcresult`.

These focused results and owner approval do not replace a full same-revision
release gate. Re-run applicable gates after changes; inspect result bundles
rather than inferring a pass from an app launch or a historical checkpoint.

### Adaptive And Fold-Aware Layout Checks (1.2.0)

The October 28, 2026 Duo work has focused simulator/direct-launch evidence,
not physical-Duo approval or a new release gate. The Mac unit suite passed
137 tests with the exhaustive distractor audit excluded. Ordinary iPhone
checks passed partial-answer rotation/submission, fixed correction/replay,
short-wide recovery, and the large-text dedicated Answer page. Representative
iPad checks passed partial-answer rotation, keypad correction/session summary,
and stable Library columns. Library search continuity also passed on iPhone
and iPad; direct Mac review covered search retention and practice with both
native typing and the visible SAN keypad.
On an iOS 26.5 simulator, partial-answer rotation/submission and retained
Library search also passed; the short landscape Library test scrolls to its
filtered result rather than assuming it starts in the visible viewport.

Direct Duo simulator review covered closed/open shell transitions, retained
Library query/scope/detail, partial SAN and board-selection continuity,
automatic dismissal of an obsolete Answer page, Special-menu shortcuts,
book/tabletop fold clearance, Game Info, and pause/resume. Fold regions use
the iOS 27.1 API behind availability checks; OS 26 retains the ordinary path.
Two final Duo functional tests passed partial-answer rotation/submission and
compact-keypad shortcuts, correction, and a complete three-move summary.
Evidence is in ignored `.build/duo-*` logs/result bundles and review images.

On October 29, 2026, the owner confirmed gameplay and Library viewing on
physical iPhone, iPad, and Mac. This completes the ordinary-device manual
smoke review for the adaptive-layout changes, not physical-Duo acceptance or
a new exhaustive accessibility/purchase/synchronization certification.
That candidate was version 1.2.0 (build 5). Its source-and-unsigned-bundle
gate completed on October 29 against product commit `75b341d` and
SwiftChessTools `7dae023`, using the verified checkpoints below:

- Owner-run exhaustive Mac catalog audit: 1 passed, no failures (about 48 minutes).
- Primary iPhone: 191 passed, 3 intentional skips, and 2 initial failures.
  Both failures passed focused reruns: the stale About-version assertion was
  repaired and the live-training accessibility audit passed in a fresh process.
  The separate supporting-screen accessibility audit also passed.
- Compact iPhone: all 12 passed. iPad: all 10 passed. Mac unit tests: all 137
  passed, excluding only the separately verified exhaustive audit.
- Universal iOS Simulator (`arm64`/`x86_64`) and arm64 Mac Release builds passed
  and report 1.2.0 (5). Framework placement/runpaths, icons, generated Debug
  identities, Release catalog resources, StoreKit-fixture exclusion, and
  Debug-only fixture exclusion passed.

The first primary attempt also exposed an off-screen simulator Search key;
the test now sends Return through the field when that key is not hittable.
The About test reads its expected version/build from the test bundle instead
of hardcoding the previous release. The live-training audit now runs in a
separate fresh, serial invocation, like the supporting-screen audit. These
are test/runner repairs; application, core, project, and dependency sources
remain unchanged from the audited candidate. The compact checkpoint was
retained after a runner handoff interruption; the iPad-onward resume completed
with `ChessNotationFluency validation passed.`

The 1.2.0 primary skips had three reasons: opt-in local StoreKit
UI simulation, regular-width Library columns on a compact phone (covered on
iPad), and the platform-independent exhaustive audit (passed separately on Mac).
Optional Mac UI automation was not run; the owner's physical Mac smoke review
is recorded above. No new physical-Duo acceptance is claimed.

Detailed bundle paths, outcomes, and resume logs are recorded in ignored
`.build/cnf-1.2.0-build5-validation-evidence.json`.

The separately authorized distribution checks subsequently passed: signed
iOS and universal Mac archives and exports were inspected for identity,
signatures, Production iCloud entitlements, Mac sandbox/file access,
architectures, resources, privacy manifests, matching dSYMs, and exclusion of
Debug/StoreKit fixtures. Both uploads processed and export compliance was
completed. The owner installed the exact TestFlight 1.2.0 (5) candidate on
iPhone, iPad, and Mac and confirmed practice and Library behavior on each.

On October 29, 2026, both platform versions were submitted and verified
`Waiting for Review` in App Store Connect, with automatic release after
approval. macOS was subsequently verified `Ready for Distribution` in App Store
Connect; the owner confirmed iOS/iPadOS approval by October 31, 2026. Both
platform versions are therefore approved, with automatic release enabled.
Storefront propagation was not separately rechecked as part of this gate.
There were no subsequent product edits for that candidate; the following Xcode
metadata-only edits advanced the project/scheme last-upgraded markers from 27.0
to 27.1.

For future fold-layout changes, run `TrainingStageLayoutTests` plus functional
`testLibrarySearchSurvivesNavigationAndRotation`,
`testPartialSANSurvivesRotationBetweenTrainingCompositions`, and
`testQuickPracticeKeypadCorrectionAndThreeMoveSummary` on the relevant
destinations. Run simulator UI tests serially (`-parallel-testing-enabled NO`)
so orientation and fold state do not compete between test runners.

Review the following in Device Hub's Duo simulator, and on physical hardware
when available:

1. Search Library, choose a scope/game, then close, open, rotate, and resize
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
   buffer and board geometry. Detach the iPad keyboard to check touch-only input.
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

The physical-iPad Full Keyboard Access Tab-order limitation is accepted and
deferred; normal external-keyboard SAN entry remains part of regression review.
Record new failures and acceptance in the current validation notes, not a new
numbered milestone checklist.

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

Use `DesignSystem.md` for the scenario inventory and layout contract, and the
physical-device and accessibility review below for hands-on regression.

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

1. Confirm the intended version/build and exact source revision. Complete the
   applicable same-revision automated gate and physical-device acceptance.
2. Build signed iOS/iPadOS and Mac Release archives; inspect export products,
   shipped resources, icons, framework layout, runtime paths, privacy manifests,
   and Debug/StoreKit-fixture exclusion.
3. Confirm iOS/iPadOS private iCloud entitlements and Mac App Sandbox plus
   read-only user-selected PGN access. Inspect archive signing, not just project
   settings or unsigned simulator artifacts.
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
6. Reconcile version-specific copy/media, App Privacy answers, and review notes
   with the candidate. Submission, account changes, and public release remain
   separate authorization boundaries.

### Free-Library Rollout

The 1.3.0 (build 6) local candidate includes the full catalog and PGN import.
Removing StoreKit from the app does not remove the legacy Full Game Library
product from sale. Keep the existing app record and bundle IDs; this is a
normal update, not a new listing or a private-data migration.
Build the 1.3.0 distribution candidate against the validated SwiftChessTools
revision `7dae023`, preserving the sibling-package layout in an isolated
source snapshot if the working SwiftChessTools checkout has unrelated edits.

1. The iOS/iPadOS and Mac 1.3.0 drafts were created on November 29, 2026.
   Creating a draft enabled editing of the shared age questionnaire; both
   Shared Location and Dating and Relationships were answered No and read
   back after saving. The calculated rating remained 4+ and the app-version
   reminder cleared. Recheck the questionnaire before submission. The
   [published deadline](https://developer.apple.com/news/?id=yxkh08us) was
   January 12, 2027. Refresh any paid-feature imagery after owner validation,
   using [the product copy reference](AppStoreProductPageCopy.md); the draft
   text is already saved.
2. Coordinate the legacy purchase retirement with Apple before setting any
   removal date. [Apple's removal guidance](https://developer.apple.com/help/app-store-connect/manage-in-app-purchases/set-availability-for-in-app-purchases/)
   calls for advance announcement and stopping in-app promotion at least 31
   days before removal, ending promotions, and notifying Apple. Even though
   the legacy purchase is non-consumable, ask Apple if sufficient notice cannot
   be provided rather than assuming an exception.
3. Verify the free update is obtainable on iPhone/iPad and Mac before turning
   off the legacy product. Older builds still use their original purchase flow;
   retiring it first can leave an older installation with a locked catalog and
   no working purchase path. Only after verification, the appropriate notice
   period, and explicit authorization, remove the legacy product from sale
   without deleting the product record. Verify the product status and the free
   update on both platforms. Publish the updated website copy in step with
   public availability rather than promising free access early.

### 1.3.0 Internal TestFlight Candidate

On November 29, 2026, signed iOS/iPadOS and universal macOS archives and
App Store distribution exports passed inspection for 1.3.0 (6) from app
commit `a554c5d` and SwiftChessTools `7dae023`. Both exports use the
production iCloud container, contain byte-for-byte the audited catalog and
PGN pack, and contain neither StoreKit linkage nor Debug fixtures. Mac
entitlements retain App Sandbox and read-only access to user-selected PGNs.
All 43 focused catalog, SAN, and layout checks passed on the same frozen
source. The unchanged exhaustive catalog audit was not rerun.

App Store Connect processed both iOS/iPadOS and native macOS builds 6. Both
builds' export-compliance answers were saved, and both were verified as
Testing in Owner Preflight (one internal tester). The initial Mac upload
failed at receipt with expired credentials; the same inspected archive
uploaded successfully on one retry, without rebuilding or changing the
build number. No build was submitted for App Review or added to an external
group. The legacy purchase and public release settings were left unchanged.

Local evidence is under ignored `.build/cnf-1.3.0-build6-archives/`.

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
