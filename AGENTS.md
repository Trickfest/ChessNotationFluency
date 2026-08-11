# Chess Notation Fluency Guidance

This file applies to the independent repository at
`/Users/markharris/src/chess-workspace/ChessNotationFluency`. Also read the
parent workspace `AGENTS.md`, `ChessNotationFluencyNextSteps.md`, and
`ChessNotationFluencyImplementationPlan.md`. This child guidance overrides the
workspace guidance when it is more specific.

## Repository Status And Visibility

This is a private product repository. Keep the local repository independent
from the metadata-only parent workspace repo, use `origin` as the canonical
GitHub remote, and keep the GitHub repository private throughout development
and through the first App Store release.

Phase 2, Step 3 established the universal Xcode scaffold and passed its iPhone,
iPad, and Mac validation and launch checks. The current foundation screen is not
the product UI. Phase 3 must remain fixture-driven and design-only until the
user signs off.

## Design-First Product Gate

Build the complete fixture-driven UI layout before implementing business or
game logic. The user must approve the iPhone, iPad, and Mac design and
interaction flow before implementation of:

- training-session sequencing or scoring
- SAN grading or plausible answer generation
- PGN catalog loading and phase selection
- persistence, file coordination, or iCloud behavior
- purchase or content-unlock behavior

Placeholder navigation and fixture data are appropriate during the design
milestone. Clearly label controls whose behavior is intentionally deferred.

## Architecture Boundary

- Use native Swift and SwiftUI for the product experience.
- Consume `ChessCore` and `ChessUI` from sibling `../SwiftChessTools`.
- Keep app-specific presentation, session, grading, catalog, storage, and
  product behavior here.
- Move code into `SwiftChessTools` only when it is genuinely reusable across
  chess applications. Follow that repo's `AGENTS.md` and documentation/testing
  requirements when doing so.
- Do not add Stockfish, Arasan, or another chess engine. Version 1 is an
  offline, curated-PGN training tool.
- Preserve the sibling dependency during local development unless the user
  explicitly requests a remote package dependency.

## Validation

Run `Scripts/validate.sh` after scaffold or project-configuration changes. It
executes the iPhone unit/UI tests, iPad build, Mac unit tests/build, and runtime
framework-layout checks. Follow `Docs/Validation.md` for direct-launch smoke
commands. Local validation is required; GitHub-hosted workflows are optional
diagnostics and must not become a release gate.

Keep generated products, DerivedData, SwiftPM caches, signing material, and
Xcode user state untracked. Update product and validation documentation when
the project structure or required checks change.
