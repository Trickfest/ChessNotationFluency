# Chess Notation Fluency

Chess Notation Fluency is a planned Apple-native training app for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Current Status

Phase 2, Step 3 is complete. The repository contains a native universal SwiftUI
application scaffold that builds for iPhone, iPad, and Mac, plus app-owned core,
unit-test, and UI-test targets. The current screen is deliberately a neutral
foundation marker, not the product UI.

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

## Project Structure

- `ChessNotationFluency`: universal SwiftUI app target.
- `ChessNotationFluencyCore`: UI-independent app-owned framework linked to
  `ChessCore`; it currently contains only a foundation marker.
- `ChessNotationFluencyTests`: unit-test target for the app-owned core.
- `ChessNotationFluencyUITests`: application launch/UI-test target.
- `Fixtures`, `BundledContent`, and `TestResources`: reserved directories for
  later fixture-driven design, curated PGN content, and test-only resources.

## Planning Sources

The private workspace root holds the product and implementation plans; they are
intentionally not duplicated into this child repository:

- `/Users/markharris/src/chess-workspace/ChessNotationFluencyNextSteps.md`
- `/Users/markharris/src/chess-workspace/ChessNotationFluencyImplementationPlan.md`

## Validation

Run the complete scaffold gate:

```sh
Scripts/validate.sh
```

It runs iPhone unit and UI tests, builds the iPad app, runs Mac unit tests while
building the Mac app, and verifies the embedded app-owned framework layout. On
August 11, 2026, the resulting shell was also installed and launched directly
on an iPhone 17 Pro simulator, an iPad Pro 13-inch (M5) simulator, and the Mac.

See [`Docs/Validation.md`](Docs/Validation.md) for focused commands and manual
launch checks.
