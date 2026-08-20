# Changelog

All notable changes to Chess Notation Fluency will be documented in this file.

## Unreleased

### Changed

- Clarified Read & Play by removing the duplicated SAN from the response-bar
  row and placing it directly in the board instruction, such as `Move the piece
  to e4`. The instruction is more prominent across platforms—with an additional
  size increase on Mac—and its canonical SAN is highlighted in the shared teal
  accent while the pointing-hand symbol and move-strip notation remain intact.
- Implemented Step 16: Home now uses remembered `Start
  Practice`; Customize Practice adds Mixed, full-move rounds, and Full Game;
  successful starts persist their configuration locally; Practice Again avoids
  the previous game when possible; and unfinished sessions are never restored
  after process termination. Hands-on review and the complete cross-platform
  validation gate passed on August 19, 2026.
- Alternated SAN-to-Board selected-side exercises with Board-to-SAN opponent
  exercises in Mixed practice while reserving stable fixed-stage geometry,
  enforcing initial-position Opening starts, and reporting rounds, exercises,
  and per-direction results truthfully.
- Squared the fixed response deck so its outer surface aligns with the chessboard
  and no longer clips edge controls. It matches the board width whenever the
  complete stacked stage fits; on a height-constrained standard-size iPhone it
  may use the keypad's minimum usable width so it stays on the same screen
  instead of requiring an `Open Answer` step. Side-by-side iPad and Mac layouts
  retain an independently sized response column.
- Gave the attached-keyboard toggle its own contained 44-point surface and more
  breathing room from the SAN field and recovery actions. Replay and Reveal are
  now consistent icon-only controls on every platform, with descriptive
  VoiceOver labels and pointer help preserved. After reveal, the highlighted
  answer-detail icon stays in Reveal's original slot instead of jumping across
  Replay.
- Made the pause sheet's `Resume Practice` and `End Practice` actions equal in
  size and pinned them in an adaptive bottom action area so the secondary action
  cannot be clipped by the default iPad sheet height.
- Simplified automatic source and opponent presentations to a centered activity
  indicator with no transient visible copy, while preserving the brief pacing
  pause and a descriptive accessibility label.
- Made `Done` and `Practice Again` equal-size summary actions, strengthened the
  secondary action's dark-mode affordance with the shared accent, and reduced
  the attached-keyboard hint to `Type SAN`.
- Replaced the scroll-assisted training composition with a fixed practice stage:
  standard training keeps the board, current task, answer controls, and recovery
  actions visible without vertical scrolling, and the board does not resize as
  input, correction, reveal, or advancement state changes.
- Replaced the vertical scoresheet on the active training stage with a compact,
  one-line, horizontally scrolling move strip attached directly below the
  board at exactly the board's width. It follows the current move, keeps future
  SAN redacted in both visible and accessibility content, and does not consume
  additional vertical space as the game progresses.
- Made the app-owned SAN keypad the required touch-only typed-input surface on
  iPhone and iPad, with submission integrated into its stable five-row deck.
  Physical-keyboard entry remains available when hardware is connected, and Mac
  retains its native keyboard-first path.
- Made focused practice resolve from the actual available pane rather than a
  device category, selecting fixed stacked, side-by-side, short-wide, or
  dedicated-answer presentations for narrow, split, resizable, and future
  foldable-sized panes. Accessibility layouts may use the deliberate answer
  presentation instead of shrinking or crowding essential controls.
- Made permanent Mac navigation and practice commands reopen the app's single
  main window when it has been closed, without reintroducing multi-window
  training state.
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
- Removed Apple's general-purpose software keyboard from focused iPhone and
  iPad training. Touch input uses the fixed app keypad, while an attached
  keyboard feeds the same visible SAN buffer through a software-keyboard-
  suppressed entry surface that acquires focus even when the keyboard is
  already attached at launch. Showing or hiding the app keypad preserves the
  partial answer and fixed stage.
- Rebuilt the SAN keypad as a stable five-row deck, with wide untruncated castling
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
  advancement, the live one-line move strip, opponent replay, and in-memory
  summaries.
- Shared SAN input buffer and canonical app keypad with castling and promotion
  shortcuts, physical-keyboard availability monitoring on iPhone and iPad,
  manual keypad override, and native Mac focus, Return, Escape, and menu paths.
- Functional UI coverage for live typed correction, multiple-choice and
  SAN-to-Board automatic advancement, pause/resume during the success cue, a
  complete three-move session and summary, touch-only app-keypad enforcement,
  injected external-keyboard visibility and shared-buffer policy, and matching
  Home/About development identities, while retaining the complete
  design-fixture suite.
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
