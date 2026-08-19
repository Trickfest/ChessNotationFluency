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

Set `RUN_MAC_UI_TESTS=1` to include the representative Mac fixed-stage UI test
when the desktop is available for XCTest automation.

The script performs:

- iPhone unit tests plus the complete design-fixture and functional UI suites
- compact-iPhone portrait and landscape fixed-stage, adaptive Practice,
  immediately available multiple-choice answers, touch-only keypad, move-strip,
  and recovery-control UI tests
- representative iPad fixed-stage, portrait and landscape actual-pane layout,
  adaptive Practice, move-strip, keypad, and recovery-control UI tests
- live correct-answer automatic advancement plus touch-only app-keypad and
  injected external-keyboard visibility/shared-buffer policy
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

## Last Recorded Baseline Evidence

The fixed-stage Steps 8–15 candidate passed the complete gate on August 15,
2026, with Xcode 26.6 on macOS 26.5.2. The destinations and results were:

- iPhone 17 Pro simulator, iOS 26.5: 100 of 100 tests passed, comprising 67
  unit tests and 33 UI tests
- iPhone 17e simulator, iOS 26.5: 12 of 12 compact portrait/landscape
  fixed-stage, keypad, move-strip, multiple-choice, recovery, and adaptive
  Practice tests passed
- iPad Pro 13-inch (M5) simulator, iPadOS 26.5: eight of eight fixed-stage,
  actual-pane, move-strip, keypad, recovery, and adaptive Practice tests passed
- arm64 Mac, macOS 26.5.2: 67 of 67 unit tests passed while building the app
- every framework embedding, Mac runpath, Icon Composer resource, bundle
  declaration, and generated Debug build-identity assertion passed

After the required gate, the separately authorized representative Mac UI test
also passed one of one. It reopened the single main window through the permanent
Go command when XCTest supplied a menu-only launch, entered a real session in
the physical-keyboard-first layout, toggled the optional keypad through the
native Practice menu, and verified that the board and response-deck frames did
not change.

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

This evidence supersedes the August 14 pre-refinement baseline. It does not
replace the hands-on Step 15 review or the deferred physical iPhone/iPad and
real external-keyboard checks.

After the move-strip attachment and initial-attached-keyboard refinement later
on August 15, deliberately focused validation was run instead of repeating the
complete gate: all 14 `TrainingStageLayoutTests` passed; a compact-iPhone test
kept the typed-SAN board, full keypad, and response deck on one fixed screen;
the iPad external-keyboard UI test accepted text before any answer-field tap,
preserved the buffer while switching the app keypad, and verified separation
between the answer, keyboard toggle, and recovery action; and the iPad pause
fixture kept its two equal-size actions visible and hittable. The arm64 Mac
application also built successfully. The full-gate counts above remain the last
complete baseline and predate this focused refinement.

The subsequent icon-only recovery refinement was checked with the focused
iPhone replay/reveal journey: Replay retained its frame, the highlighted
answer-detail control occupied Reveal's former frame, all three revealed moves
still produced an honest `Shown` summary, and the arm64 Mac app built
successfully. The complete gate was not repeated for this visual-only change.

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

## Step 16 Hands-On Review

Status: Implementation candidate ready on August 19, 2026. At the user's
request, broad automated validation is deliberately paused until this manual
review is complete. Focused configuration, catalog, and session-engine tests
and quiet platform build checks are the only pre-review evidence; do not treat
them as the complete gate.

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
4. Change Customize Practice and leave without starting; Home must retain the
   earlier setup. Start successfully, relaunch, and confirm Home now remembers
   the new setup. `Practice Again` must reuse it and choose a different eligible
   game when possible.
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

After hands-on approval, run `Scripts/validate.sh` and reconcile any existing UI
tests with the approved Step 16 wording and behavior before closing the step.

## Step 15 Functional Learning-Loop Review

Status: Approved on August 16, 2026. The user exercised the current learning
loop and UI across iPhone, iPad, and Mac and approved the Step 15 checkpoint.
The procedure below is the historical Step 15 regression reference; Step 16
changes its Home wording, defaults, length semantics, and available modes.

Use the built iPhone and iPad products in simulators and the Mac product on the
Mac. Start each application without a `-designState` or legacy `-prototype…`
argument so the review exercises product behavior rather than a visual fixture.

On at least one iPhone simulator:

1. From Home, choose `Quick Practice` and confirm one action reaches a real
   three-move exercise backed by one of the four bundled games.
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
   remains explicit, and the summary counts the exercise as `Shown` without an
   attempt or first-try credit when nothing was submitted.
6. Complete all three learner moves and open the concise session summary. Check
   its completed-move, first-attempt, and attempt totals against what you just
   did. Confirm `Done` and `Practice Again` have equal button frames and that the
   secondary action remains visibly button-like in dark mode, then return Home.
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

The Step 15 review is deliberately an in-memory functional checkpoint. Do not
interpret the sample Home statistics, Progress, Library browsing,
profile/storage, or Settings values as live data. Profile persistence, Progress
history, iCloud coordination, PGN import, purchases, and relaunch recovery
remain later implementation phases. Contextual Game Info opened from a live
training session does use the selected catalog game's metadata. The permanent
`Import PGN` control should still present the future-feature explanation.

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
