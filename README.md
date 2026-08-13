# Chess Notation Fluency

Chess Notation Fluency is an Apple-native training app in development for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Current Status

Phase 3 Steps 4 through 6 are complete as a review candidate; Step 7's
mandatory design review is still pending.
Step 4's permanent cross-platform route model, screen
ownership, presentation behavior, and Mac command structure were approved on
August 12, 2026, and are specified in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md).

Steps 5 and 6 now form a complete fixture-driven review candidate. Its 35-state
catalog covers launch and profile recovery, the adaptive browsing shell,
practice configuration, both training directions, White and Black perspectives,
keyboard/keypad/multiple-choice inputs, feedback and completion, supporting
destinations, appearance presets, and native Mac commands. The user approved
the initial visual direction on August 12, 2026. Step 7's explicit iPhone,
iPad, and Mac sign-off remains required before any product business or game
logic begins.

The visual language and exact state catalog are documented in
[`Docs/DesignSystem.md`](Docs/DesignSystem.md). The hands-on review procedure is
in [`Docs/DesignReview.md`](Docs/DesignReview.md).

The repository must remain private throughout development and through the first
App Store release. No license or public reuse grant is offered at this stage.

## Planned Product Boundary

- Native SwiftUI app for iPhone, iPad, and Mac.
- Minimum platforms: iOS/iPadOS 26 and macOS 26, matching the current
  `SwiftChessTools` baseline.
- Sibling dependency: `../SwiftChessTools`, using `ChessCore` and
  `ChessUI`.
- No chess engine dependency. Curated PGN games provide deterministic training
  material.
- App-specific sessions, grading, catalog selection, persistence, and product
  UI stay in this repository.

The first implementation milestone is a complete fixture-driven UI prototype.
Business logic, game logic, persistence, and iCloud behavior begin only after
the user has reviewed and approved that design.

## Information Architecture

The approved permanent version 1 structure is documented in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md). It covers
first launch and profile recovery, the browsing shell, focused practice flow,
Settings and storage management, adaptive iPhone/iPad/Mac placement, and native
  Mac menus and shortcuts. It is the baseline implemented by the fixture UI.

## Project Structure

- `ChessNotationFluency`: universal SwiftUI app target.
- `ChessNotationFluencyCore`: UI-independent app-owned framework linked to
  `ChessCore`; it currently contains only a foundation marker.
- `ChessNotationFluencyTests`: unit-test target for the app-owned core.
- `ChessNotationFluencyUITests`: application launch/UI-test target.
- `ChessNotationFluencyApp/AppIcon.icon`: shared Icon Composer document using
  the selected concept artwork to generate the iPhone, iPad, and Mac icons.
- `Design/AppIcon`: selected concept source plus prior editable SVG and
  flattened design references retained for future icon iteration.
- `Fixtures`, `BundledContent`, and `TestResources`: reserved directories for
  later curated PGN content and test-only resources.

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

It runs the full iPhone unit/UI suite, targeted compact-iPhone and iPad adaptive
UI checks, Mac unit tests/build, and embedded-framework layout checks. The UI
suite inventories all 35 design states and exercises the primary fixture
journeys, appearance presets, and portrait/landscape training geometry. The
gate also verifies that Xcode generated and declared the shared application icon
inside all three platform bundles.

See [`Docs/Validation.md`](Docs/Validation.md) for focused commands and manual
launch checks.
