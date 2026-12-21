# Changelog

User-facing changes by source version. These entries do not indicate current
App Store availability.

## 2.2.0

### Added

- Correct a recorded move with the board or notation and keep the later
  legal moves. Repair the first conflict, insert a missing turn or delete
  an extra move. Review the effect on the result before saving.
- Jump to a move in longer recordings. Add or undo one of six annotations
  on a move and copy a finished recording as PGN, including those marks.

### Changed

- Use [SwiftChessTools 1.8.0](https://github.com/Trickfest/SwiftChessTools/releases/tag/v1.8.0)
  for development and distribution.

### Fixed

- On Mac, keep the selected game open when resizing Library from two
  columns to one. Removing the game list during a drag could crash the app.
- Keep an unfinished move when opening review with a hardware keyboard
  connected. A quick switch away from the input field could freeze the
  scoresheet on iPhone or iPad.
- Restored optional Arasan scores in Play Against Otter when the app or an
  enclosing folder has spaces in its name. The app and the isolated test
  host now use [ArasanEmbedded 1.8.1](https://github.com/Trickfest/ArasanEmbedded/releases/tag/v1.8.1)
  with the same bundled network.
- Clarified when a development build has no matching release tag.
  Licenses & Source now reserves the source link for the exact tagged build.

## 2.1.0

### Added

- Remember Play & Record choices on this device, including spoken replies,
  score, side, and separate notation preferences for Otter and recording.
  Resuming still uses the settings saved with that game. Remember keypad
  visibility when a physical keyboard is available.
- Flip the recording board or Verify Position and keep the orientation
  throughout that game, including corrections and relaunches.
- Choose Resume Game, Save & Exit, New Game or Abandon Game directly
  after pausing. Preview a new setup without losing the saved game.
- Open the [source for build 11](https://github.com/Trickfest/ChessNotationFluency/tree/v2.1.0-b11)
  from Settings → Acknowledgements → Licenses & Source.

### Changed

- Use SwiftChessTools 1.7.0 for development and distribution, including
  stricter validation of custom starting positions in imported PGNs.

## 2.0.0

The engine-enabled app requires Apple silicon on Mac.
The minimum OS remains 26 on iPhone, iPad and Mac.

### Added

- Play & Record on Home: play against Otter by notation, with adjustable
  strength, color, Relaxed or Strict SAN, optional spoken replies, position
  verification and optional Arasan scores. Choose live (1 s) or
  on-demand (3 s) evaluation. No engine moves in practice.
- Otter offers 11 rating bands. Match its rating or set your own, and choose
  Consistent, Balanced (default) or Adventurous replies. The app remembers
  those choices on this device.
- Record either side of a casual game by SAN or board. Review, correct and
  resume a local game; export finished games as PGN or save a copy to Library.
- Identify openings offline by position, including transpositions. Keep the
  last recognized Lichess opening and ECO code in both play and recording,
  and include them in PGN exports. See the full variation for any selected
  move in Verify Position.
- Show exact Syzygy outcomes for covered endgames when evaluation is on.
  Include all three- and four-piece endings, rook and pawn versus rook and
  its four promotion continuations. Uncovered positions use normal search.
- Both models are bundled for offline play from first launch. Added offline
  acknowledgements and license texts.
- Settings → Acknowledgements → Licenses & Source links to the matching
  GitHub source for version 2.0.0 (build 10).

### Changed

- The app’s own code, documentation and icon use the MIT License.
  Settings includes offline engine notices and Eigen source information.
- Build the release runtime from pinned sources with a CPU-only configuration,
  retaining privacy manifests for the runtime, Abseil and Protobuf Lite.

### Fixed

- Rapid hardware typing on iPad shares a single answer with the visible
  SAN keypad, so earlier edits no longer replace newer characters.
- Library search stays available beside the sidebar on the unfolded
  iPhone Duo, even when Game Info opens in a separate screen.
- Showing or hiding the SAN keypad on Mac keeps the insertion point in your
  answer, so typing continues where you left off.
- Play & Record keeps Play Move visible on portrait iPads with larger text
  and on the iPhone Duo outer display with Live evaluation. Narrow portrait
  title bars now show “Play Otter” without truncation.
- Home shows Preparing Practice until startup storage is ready, so the first
  enabled tap starts the session.
- Saving practice no longer overwrites newer progress already available on the
  device or restores history from before a synchronized statistics reset.
- Deleted imported games stay deleted when local and iCloud storage reconnect.
  You can still deliberately import the same game again.
- Ending practice early reports completed rounds and exercises against the
  planned totals. Watching the final move does not count as an answer, and an
  accepted final answer still completes the session if you exit during feedback.

## 1.3.0

### Changed

- Includes all 5,000 offline games and personal PGN import by default on
  iPhone, iPad, and Mac. Removes the paid unlock and purchase-restore UI
  without migrating existing practice history, imported games, or preferences.

### Fixed

- Improved light-mode contrast for Pause, Game Info, and the empty SAN answer
  prompt. Kept keypad symbols, the answer readout, and move-strip notation
  readable at larger accessibility text sizes without shrinking touch targets.

## 1.2.0

### Added

- Fold-aware training on iPhone Duo places the board and answer controls in
  separate usable regions around an active crease.
- Compact and six-column SAN keypads preserve full-size keys in narrow panes.
  Castling and promotion remain available from a labeled Special menu.
- On Mac and iPad, a physical keyboard can enter SAN while the app keypad
  remains visible, using the same answer field.

### Fixed

- Library search, scope, selection, and Game Info stay intact across resizing
  and navigation layout changes.
- Unfolding or resizing the training stage preserves partially entered SAN when
  the separate answer page rejoins the board.

## 1.1.0

### Added

- Device-local Appearance and Board Coordinates settings. Appearance follows
  the system by default, and coordinates appear outside the board unless
  changed.

### Fixed

- Applied appearance settings consistently to the app and its sheets.
- Kept the training board from shifting at the start of a round and aligned
  move highlights when coordinates appear outside the board.
- Added an explicit Cancel button to Reset Statistics on iPhone and iPad.

## 1.0.1

### Fixed

- Home uses the same neutral “Welcome!” greeting for everyone.

## 1.0

- Initial app for iPhone, iPad, and Mac. Practice chess notation using
  Watch & Write, Read & Play, or Mixed exercises, with typed or multiple-choice
  answers.
- Browse the offline Lichess game library, start practice from a chosen game,
  and import personal PGNs.
- Keep practice progress and recent sessions on-device or in private iCloud
  storage. Supports VoiceOver, Dynamic Type, and reduced motion.
