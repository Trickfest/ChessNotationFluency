# Changelog

All notable changes to Chess Notation Fluency will be documented in this file.

## Unreleased

### Changed

- Adapted Practice to the actual available iOS pane: direction choices share
  one row whenever they fit on iPhone or iPad, comfortable or compact vertical
  density is selected from the available height, and scrolling remains the
  fallback. Narrow panes, accessibility text sizes, and Mac retain the ordered
  vertical direction layout.
- Tightened compact multiple-choice exercises so each new prompt brings its
  complete answer grid into view, answer and recovery controls use less visual
  height without shrinking their touch targets, and the redundant choice
  instruction no longer occupies the footer.
- Streamlined routine exercise feedback to one brief `Correct` confirmation
  followed by automatic advancement, while retaining concise targeted coaching
  for wrong answers and explicit pacing after `Show Answer` or `Show Move`.
- Made the app SAN keypad a distinct input mode on iPhone and iPad: selecting
  it dismisses Apple's software keyboard, preserves the shared partial answer,
  and still accepts physical-keyboard input without reopening the software
  keyboard.
- Rebuilt the SAN keypad with stable adaptive rows, wide untruncated castling
  shortcuts, single-line promotion and editing controls, and reliable touch
  targets across iPhone, iPad, and Mac layouts.
- Distinguished exercises resolved with `Show Answer` or `Show Move` from
  correctly answered exercises so they receive no false first-try credit and
  appear separately as `Shown` in the live session summary.

### Added

- Automatic per-build Debug identities combining a UTC timestamp with a short
  random token, shown discreetly on Home and in full alongside the canonical
  version in About without modifying tracked source or App Store numbering.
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
- Completed the mandatory Step 7 hands-on design review for iPhone, iPad, and
  Mac, authorizing implementation through the first functional learning-loop
  checkpoint.
- Four-game, data-driven Lichess training catalog with CC0 provenance, player
  and event metadata, ratings, curated phase checkpoints, feature occurrences,
  session-length eligibility, and validation across all 296 source plies.
- Deterministic, UI-independent training engine for White and Black practice,
  later-phase orientation, selected-side sequencing, opponent replay, 3/5/10
  move sessions, pause/resume, safe exit, and per-exercise results.
- Strict canonical SAN assessment with targeted diagnostics for captures,
  pawn-file notation, destination, capitalization, disambiguation, castling,
  promotion, check, and mate.
- Deterministic SAN-feature-aware multiple-choice generation with exactly one
  canonical answer and a safe three-choice fallback.
- Live Board-to-SAN and SAN-to-Board integration in the approved UI, including
  wrong and illegal board-attempt handling, correction without timeline
  advancement, real scoresheets, opponent replay, and in-memory summaries.
- Shared SAN input buffer and canonical app keypad with castling and promotion
  shortcuts, physical-keyboard availability monitoring on iPhone and iPad,
  manual keypad override, and native Mac focus, Return, Escape, and menu paths.
- Functional UI coverage for live typed correction, multiple-choice and
  SAN-to-Board automatic advancement, pause/resume during the success cue, a
  complete three-move session and summary, software-keyboard dismissal with
  partial-answer preservation, and matching Home/About development identities,
  while retaining the complete design-fixture suite.
- A secondary `Replay Move` action for Watch & Write that restores the exact
  pre-move board before replaying the source move, including captured pieces,
  without changing the session timeline or a partially entered SAN answer.
- `Show Answer` for Watch & Write and `Show Move` for Read & Play, with concise
  revealed-answer feedback, explicit Continue pacing, retained prior attempts,
  and the canonical source move applied only where Read & Play requires it.
- Native recovery-action placement across adaptive training layouts plus a Mac
  Practice-menu `Replay Move` command with Command-R.
- Unit and functional UI coverage for replaying a capture, preserving partial
  input, revealing before or after a wrong attempt, honest summary accounting,
  and continuing the real source-game sequence afterward.
