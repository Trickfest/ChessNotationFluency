# Validation

## Required Local Gate

Run from the repository root:

```sh
Scripts/validate.sh
```

Optional environment overrides select different installed simulators:

```sh
IOS_SIMULATOR_NAME='iPhone 17 Pro' \
COMPACT_IOS_SIMULATOR_NAME='iPhone 17e' \
IPADOS_SIMULATOR_NAME='iPad Pro 13-inch (M5)' \
Scripts/validate.sh
```

The script performs:

- iPhone unit tests plus the complete design-fixture and functional UI suites
- compact-iPhone portrait and landscape training-layout, adaptive Practice,
  immediately visible multiple-choice answers, and recovery-control UI tests
- representative iPad training-presentation, portrait and landscape layout,
  adaptive Practice, and recovery-control UI tests
- live correct-answer automatic advancement plus app-keypad/system-keyboard
  input-mode transitions with partial-answer preservation
- Mac unit tests while building the Mac application
- embedded `ChessNotationFluencyCore` framework checks for iOS and macOS
- a Mac runtime-search-path check for the embedded framework
- generated Icon Composer resources and bundle declarations for iPhone, iPad,
  and Mac
- generated Debug build-identity resources for iPhone, iPad, and Mac

All generated output stays under ignored `.build/xcode-validation`.
The Mac test build disables code signing so this source-validation gate does not
depend on interactive access to a developer certificate. Distribution signing
and release-candidate validation remain separate release checks.

The current Steps 8–15 functional-loop candidate passed this complete gate on
August 14, 2026, with Xcode 26.6 on macOS 26.5.2. The destinations and results
were:

- iPhone 17 Pro simulator, iOS 26.5: 82 of 82 tests passed, comprising 54 unit
  tests and 28 UI tests
- iPhone 17e simulator, iOS 26.5: seven of seven compact portrait/landscape
  training-layout, adaptive-Practice, multiple-choice, and recovery-control
  tests passed
- iPad Pro 13-inch (M5) simulator, iPadOS 26.5: six of six presentation,
  portrait/landscape training-layout, adaptive-Practice, and recovery-control
  tests passed
- arm64 Mac, macOS 26.5.2: 54 of 54 unit tests passed while building the app
- every framework embedding, Mac runpath, Icon Composer resource, bundle
  declaration, and generated Debug build-identity assertion passed

Each Debug target build generates a fresh UTC timestamp and eight-character
random token in `DevelopmentBuildIdentity.plist` inside the built app bundle.
The validation gate checks the resource on all three platforms. Generation
uses a sandboxed Xcode build phase with a declared source-script input and
bundle-resource output; it does not edit the repository or replace the
release-controlled `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` values.
The full iPhone UI suite also verifies that Home and About display the same
generated token while About retains the canonical `0.1.0 (1)` version.

The adaptive-Practice check proves that direction choices stack in portrait,
share a row when a wide iPhone or iPad pane can fit them, return to a stack for
accessibility text sizes, keep Start Practice immediately visible on the tall
13-inch iPad landscape pane, and retain a scrollable path to the action on a
low-height iPhone landscape pane.

The compact multiple-choice checks play through a real three-move catalog
slice, verify that all four third-move choices are visible without a
test-initiated scroll, and confirm that the choices plus `Replay Move` and
`Show Answer` remain nonoverlapping, immediately hittable, and at least 44
points high. A separate Accessibility 3 fixture check permits scrolling while
proving every answer remains reachable.

This supersedes the earlier Steps 5 and 6 design-candidate run as the current
automated implementation evidence. It does not replace the hands-on Step 15
review or the deferred physical iPhone/iPad and real iPad-keyboard checks.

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
Use that ordinary launch for the Step 15 functional review described below.

## Step 15 Functional Learning-Loop Review

Use the built iPhone and iPad products in simulators and the Mac product on the
Mac. Start each application without a `-designState` or legacy `-prototype…`
argument so the review exercises product behavior rather than a visual fixture.

On at least one iPhone simulator:

1. From Home, choose `Quick Practice` and confirm one action reaches a real
   three-move exercise backed by one of the four bundled games.
2. In typed Board-to-SAN practice, use the app keypad to enter an intentionally
   noncanonical answer. Confirm the first attempt is marked incorrect, the
   feedback explains the notation issue, and the scoresheet and source timeline
   do not advance.
3. Before submitting another answer, enter a partial SAN and choose
   `Replay Move`. Confirm the board briefly restores the pre-move position,
   returns through the same source move, and retains both the partial answer and
   the current exercise. Use a capture exercise to verify the captured piece is
   visible again before the replay.
4. Edit or clear that same answer and submit the canonical SAN. Confirm one
   brief `Correct` cue appears, no Continue tap is required, and the opponent's
   actual source-game reply appears before the next learner move. The cumulative
   scoresheet should advance in White/Black order.
5. In another Watch & Write exercise, choose `Show Answer`. Confirm the
   canonical SAN appears as an answer rather than green `Correct`, Continue
   remains explicit, and the summary counts the exercise as `Shown` without an
   attempt or first-try credit when nothing was submitted.
6. Complete all three learner moves and open the concise session summary. Check
   its completed-move, first-attempt, and attempt totals against what you just
   did, then return to Home.
7. Open `Customize Practice` and sample both perspectives, all four phase
   choices, 3/5/10-move lengths, multiple choice, and SAN-to-Board. For
   SAN-to-Board, confirm a wrong or illegal board attempt leaves the source
   position in place. Choose `Show Move` and confirm the canonical source move
   is presented without green `Correct` or false learner credit, then Continue
   through the opponent's real reply.
8. Pause and resume a session, then start another and end it early. Confirm the
   early summary retains only work completed during that in-memory session.

Repeat representative Quick Practice and configuration launches on the iPad
simulator and Mac. Pay particular attention to board fit, the selected-side
orientation, the scoresheet's active cell, keypad visibility, Return-to-submit
on Mac, and the approved compact versus side-by-side layouts. On iPhone and
iPad, show Apple's software keyboard, enter a partial SAN, then choose the app
keypad. Confirm the system keyboard closes immediately and the partial answer
remains. When a physical keyboard is available, confirm it can still type,
delete, and submit while the app keypad remains visible.

The Step 15 review is deliberately an in-memory functional checkpoint. Do not
interpret the sample Home statistics, Progress, Library browsing,
profile/storage, or Settings values as live data. Profile persistence, Progress
history, iCloud coordination, PGN import, purchases, and relaunch recovery
remain later implementation phases. Contextual Game Info opened from a live
training session does use the selected catalog game's metadata. The permanent
`Import PGN` control should still present the future-feature explanation.

### Deferred Physical-Device And Keyboard Checks

The repeatable automated iPhone and iPad evidence is simulator-only. Physical
iPad visual and use review is underway, but simulator builds and
keyboard-visibility state tests do not prove attaching and detaching a real
iPad keyboard or the revised input-mode path on hardware. The following remain
manual physical-device checks:

- touch and drag feel on an actual iPhone and iPad
- physical-keyboard connection and disconnection notifications
- automatic keypad hiding and restoration during those transitions
- preserving a partially entered SAN answer while a keyboard is attached or
  removed
- dismissing Apple's software keyboard when the app keypad is selected on a
  physical iPhone or iPad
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
tries, `0` attempts, and `3` shown, and that Read & Play's `Show Move` continues
into the real opponent reply.

Additional DEBUG keyboard-state arguments support deterministic visibility
coverage without claiming hardware validation:

```text
-functionalKeyboardConnected
-functionalKeypadShown
-functionalPresentationDelay <seconds>
-functionalCorrectAdvanceDelay <seconds>
```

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
