# Chess Notation Fluency

Chess Notation Fluency is a planned Apple-native training app for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Current Status

This repository contains the Phase 2, Step 2 repository baseline only. The
universal Xcode app skeleton and product UI have not been created yet.

The repository must remain private throughout development and through the first
App Store release. No license or public reuse grant is offered at this stage.

## Planned Product Boundary

- Native SwiftUI app for iPhone, iPad, and Mac.
- Planned minimum platforms: iOS/iPadOS 26 and macOS 26, matching the current
  `SwiftChessTools` baseline.
- Planned sibling dependency: `../SwiftChessTools`, using `ChessCore` and
  `ChessUI`.
- No chess engine dependency. Curated PGN games provide deterministic training
  material.
- App-specific sessions, grading, catalog selection, persistence, and product
  UI stay in this repository.

The first implementation milestone is a complete fixture-driven UI prototype.
Business logic, game logic, persistence, and iCloud behavior begin only after
the user has reviewed and approved that design.

## Planning Sources

The private workspace root holds the product and implementation plans; they are
intentionally not duplicated into this child repository:

- `/Users/markharris/src/chess-workspace/ChessNotationFluencyNextSteps.md`
- `/Users/markharris/src/chess-workspace/ChessNotationFluencyImplementationPlan.md`

## Baseline Validation

Until the Xcode project is added in Phase 2, Step 3, repository validation is:

```sh
git diff --check
git status --short --branch
```

See [`Docs/Validation.md`](Docs/Validation.md) for remote verification and the
boundary between this baseline and future app validation.
