# Chess Notation Fluency

Chess Notation Fluency is an Apple-native training app in development for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Current Status

Phase 3 Steps 4 through 7 are complete. The iPhone, iPad, and Mac design was
approved on August 13, 2026. Phase 4 through Phase 6, Steps 8 through 15, now
provide the first complete in-memory learning loop. The user completed hands-on
review on all three platforms and approved Step 15 on August 16, 2026. Step 16
was implemented, reviewed, and fully validated on August 19, 2026. Step 16 is
complete. Step 17's 48-game offline catalog and live supporting screens were
reviewed and passed the complete cross-platform gate on August 20, 2026. Step
17 is complete. Step 18's schema-versioned Fluency Profile domain, detailed
exercise/session records, reproducible statistics, guarded reset semantics,
and in-memory live integration passed the complete cross-platform gate on
August 20, 2026. The user completed its hands-on review and approved Step 18 on
August 21, 2026. Step 18 is complete. Durable profile files, Progress history,
and local/iCloud coordination remain Steps 19 and 20.

Step 16 renames Home's one-action entry to
`Start Practice`, remembers the last successfully started configuration, and
adds Mixed beside the two focused modes. Mixed uses SAN-to-Board for the selected
side and Board-to-SAN for the opponent. Length becomes 3, 5, or 10 full-move
rounds, plus Full Game from the initial position. Version 1 does not restore an
unfinished session after process termination or add a Home resume action.

The implemented checkpoint includes a 48-game training catalog;
deterministic session sequencing; exact canonical SAN assessment;
plausible multiple-choice answers; both Board-to-SAN and SAN-to-Board practice;
White and Black perspectives; phase checkpoints; the SAN keypad and physical
keyboard paths; pause and safe exit; and live session summaries. Watch & Write
also supports replaying the observed move without clearing partial input, while
`Show Answer` and Read & Play's `Show Move` resolve a stuck exercise without
awarding correct-answer credit. Learner-supplied correct answers receive one
brief confirmation and advance automatically; revealed answers retain an
explicit Continue action for inspection.

The current Step 15 review refinement uses a fixed training stage. During
ordinary practice the board and response deck do not move or resize as the
exercise changes state, and the stage does not require vertical scrolling. A
redaction-safe one-line move strip supplies game context without the height of a
vertical scoresheet; it is attached directly below and always matches the
board's width. The response deck uses a square outer surface and matches the
board width when the complete stacked composition fits. On a shorter ordinary
iPhone, it may be slightly wider than the centered board to preserve the
one-screen keypad experience; wider side-by-side layouts keep a compact
independent response column. Automatic source and opponent presentations retain
their brief pacing pause but show only an activity indicator. Touch-only iPhone
and iPad practice uses the app-owned SAN
keypad with its submit action built into the fixed deck. An attached iPhone or
iPad keyboard uses the same software-keyboard-suppressed SAN buffer, including
when it is already attached at launch, while Mac retains its native
keyboard-first path and a concise `Type SAN` hint. The
composition is chosen from the actual pane geometry so stacked, side-by-side,
short-wide, and dedicated-answer presentations also cover iPad multitasking,
resizable windows, and future foldable-sized iPhone panes.

Step 4's permanent cross-platform route model, screen
ownership, presentation behavior, and Mac command structure were approved on
August 12, 2026, and are specified in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md).

Steps 5 and 6 now form a complete fixture-driven review candidate. Its 35-state
catalog covers launch and profile recovery, the adaptive browsing shell,
practice configuration, both training directions, White and Black perspectives,
keyboard/keypad/multiple-choice inputs, feedback and completion, supporting
destinations, appearance presets, and native Mac commands. The user approved
the initial visual direction on August 12, 2026, and the complete cross-platform
design on August 13, 2026. The approved UI remains the contract for product
behavior. Its fixture mode is preserved alongside ordinary catalog-backed
launches so visual regressions can still be reviewed independently from live
training behavior.

The visual language and exact state catalog are documented in
[`Docs/DesignSystem.md`](Docs/DesignSystem.md). The hands-on review procedure is
in [`Docs/DesignReview.md`](Docs/DesignReview.md).

The repository must remain private throughout development and through the first
App Store release. No license or public reuse grant is offered at this stage.

## Product Boundary

- Native SwiftUI app for iPhone, iPad, and Mac.
- Minimum platforms: iOS/iPadOS 26 and macOS 26, matching the current
  `SwiftChessTools` baseline.
- Sibling dependency: `../SwiftChessTools`, using `ChessCore` and
  `ChessUI`.
- No chess engine dependency. Curated PGN games provide deterministic training
  material.
- App-specific sessions, grading, catalog selection, persistence, and product
  UI stay in this repository.

Step 16 stores the last successfully started practice configuration and last
selected game locally for predictable Start Practice and immediate-repeat
avoidance. Step 18 records completed exercises and session summaries into a
schema-versioned temporary profile during the current app run, including exact
answer, attempt, timing, feature, and error facts from which statistics are
reconstructed. The temporary profile is deliberately not written to disk yet,
and unfinished sessions are not restored. Durable Progress history, local and
iCloud document coordination, PGN import, and purchases remain later phases.

## Information Architecture

The approved permanent version 1 structure is documented in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md). It covers
first launch and profile recovery, the browsing shell, focused practice flow,
Settings and storage management, adaptive iPhone/iPad/Mac placement, and native
  Mac menus and shortcuts. It is the baseline implemented by the fixture UI.

## Project Structure

- `ChessNotationFluency`: universal SwiftUI app target.
- `ChessNotationFluencyCore`: UI-independent app-owned framework linked to
  `ChessCore`. It owns the validated catalog, session engine, canonical SAN
  grading, SAN-feature analysis, distractor generation, and input policy.
- `ChessNotationFluencyTests`: unit-test target for the app-owned core.
- `ChessNotationFluencyUITests`: application launch/UI-test target.
- `ChessNotationFluencyApp/AppIcon.icon`: shared Icon Composer document using
  the selected concept artwork to generate the iPhone, iPad, and Mac icons.
- `Scripts/generate-development-build-identity.sh`: creates a timestamped,
  short-token identity inside each Debug app bundle without changing tracked
  source or the App Store version and build numbers.
- `Design/AppIcon`: selected concept source plus prior editable SVG and
  flattened design references retained for future icon iteration.
- `ChessNotationFluencyCore/Resources/TrainingCatalog`: the manifest and 48
  bundled Lichess PGNs used by live training.
- `Tools/CatalogCurator`: an offline Swift tool that turns a Lichess CC0
  archive into reviewable PGN and manifest candidates without coupling content
  additions to session code.
- `Fixtures`: the approved visual-state catalog, kept separate from live
  training behavior.
- `BundledContent` and `TestResources`: content guidance and test-only support.

## Planning Sources

The private workspace root holds the product and implementation plans; they are
intentionally not duplicated into this child repository:

- `/Users/markharris/src/chess-workspace/ChessNotationFluencyNextSteps.md`
- `/Users/markharris/src/chess-workspace/ChessNotationFluencyImplementationPlan.md`

## Validation

Run the complete local gate:

```sh
Scripts/validate.sh
```

The current Step 18 gate passed on August 20, 2026: 126 cases on the primary
iPhone destination (125 passed and one intentional destination-specific skip),
12 compact-iPhone UI checks, nine iPad UI checks, 90 Mac unit tests, and three
optional Mac UI tests.

It runs the full iPhone unit/UI suite, targeted compact-iPhone and iPad adaptive
UI checks, Mac unit tests/build, and embedded-framework layout checks. Fixed-
stage UI coverage verifies stable board and response-deck geometry,
the one-line redaction-safe move strip, touch-only keypad availability, and the
actual-pane layout choices without relying on a device model. The UI
suite preserves the 35-state design catalog and also exercises live catalog
selection, canonical correction, automatic correct-answer handoff,
SAN-to-Board attempts, and a complete three-move summary. Functional coverage
also checks compact multiple-choice answer visibility, capture replay,
touch-only keypad enforcement plus injected external-keyboard visibility and
shared-buffer policy, `Show Answer`/`Show Move`, separate `Revealed` summary
accounting, and matching Home/About development identities. The gate verifies
that Xcode generated and declared the shared application icon and a fresh Debug
development identity inside all three platform bundles.

See [`Docs/Validation.md`](Docs/Validation.md) for focused commands and manual
launch checks.
