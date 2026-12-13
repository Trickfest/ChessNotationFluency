# Changelog

User-facing changes by source version. These entries do not indicate current
App Store availability.

## Unreleased

### Added

- Play & Record on Home: play against Maia-3 by notation, with adjustable
  strength, color, Relaxed or Strict SAN, optional spoken replies, position
  verification and an optional Stockfish score. No engine moves in practice.
- Maia’s Advanced Options let you set your own rating and choose Predictable,
  Normal or Varied replies. The app remembers those choices on this device.
- Record either side of a casual game by SAN or board. Review, correct and
  resume a local game; export finished games as PGN or save a copy to Library.
- Both models are bundled. 2.0 targets Apple silicon on Mac. Added offline
  acknowledgements and license texts; the combined app uses AGPL-3.0-only.

### Fixed

- Showing or hiding the SAN keypad on Mac keeps the insertion point in your
  answer, so typing continues where you left off.
- Play & Record keeps Play Move visible on portrait iPads with larger text
  and on the iPhone Duo outer display with Live evaluation. Narrow portrait
  title bars now show “Play Maia” without truncation.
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

Released on the App Store for iPhone, iPad, and Mac. In post-release checks
reported December 1, 2026, the owner confirmed that practice worked, progress
synced across all three devices through iCloud, and all 5,000 games were
available without a paywall on each device.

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
