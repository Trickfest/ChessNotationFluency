# Changelog

All notable changes to Chess Notation Fluency will be documented in this file.

## Unreleased

### Added

- Universal SwiftUI application scaffold for iPhone, iPad, and Mac.
- App-owned `ChessNotationFluencyCore` framework plus unit and UI test targets.
- Local `../SwiftChessTools` dependency using `ChessCore` and `ChessUI`.
- Reserved fixture, bundled-content, and test-resource directories.
- Repeatable cross-platform `Scripts/validate.sh` gate.
- Approved Step 4 information architecture covering launch and profile routing,
  the browsing and practice journeys, platform adaptations, and native Mac
  commands.
- First fixture-driven design vertical slice: onboarding/profile placement,
  adaptive iPhone/iPad/Mac navigation, Home and practice configuration,
  Board-to-SAN training with a `ChessUI` board and app-owned SAN keypad, pause,
  summary, Progress, Library, Game Info, Settings, and the future PGN Import
  explanation.
- Native Mac Settings scene plus File, Practice, and Go commands for the
  prototype routes.
- Complete 35-state design catalog and debug browser spanning launch/profile,
  browsing, training, feedback, completion, and summary presentations.
- Board-to-SAN keyboard, app-keypad, and multiple-choice fixtures plus
  SAN-to-Board fixtures for White and Black across opening, middlegame, and
  endgame examples.
- Apple-native design-system and sign-off documentation, appearance and
  accessibility review presets, adaptive training layouts, and coherent
  `ChessCore`-verified sample positions.
- UI coverage for the complete state catalog, primary fixture journeys,
  appearance presets, compact and large iPhones, and representative iPad
  portrait/landscape layouts.
- Apple Icon Composer application icon for iPhone, iPad, and Mac.
- Cross-platform validation assertions for the generated iPhone, iPad, and Mac
  icon resources and bundle declarations.
- Reproducible unsigned Mac source-validation build that does not require
  background access to a developer signing certificate.
- Fidelity-first application-icon artwork derived directly from the selected
  concept reference rather than an interpreted redraw.
