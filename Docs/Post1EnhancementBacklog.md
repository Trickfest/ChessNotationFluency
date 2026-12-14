# Enhancement Backlog

Use this single list for proposed features, fixes and polish. These ideas
are not release commitments. Keep practice focused, the app free and usable
offline, and personal data private.

For current Play & Record behavior, see the [user journey](InformationArchitecture.md#play--record-journey)
and [architecture](PlayAndRecordArchitecture.md). Its [device checks](Validation.md#play--record-product-review)
are separate from this backlog.

## After CNF 2.0

These follow-ups do not block 2.0.

- [ ] **Make it easier to start over in Play & Record.** Make abandoning a
  saved game and starting a new one easier to find and use. Make it clear
  when the current game will be kept or discarded, and keep confirmation
  before discarding it. Decide the wording and layout during design review.
- [ ] **Flip the board in Record a Game.** Let either White or Black face
  the recorder. Keep that orientation for the rest of the game, including
  after moves, corrections, switching entry methods, and resuming the game.
  Consider the same control in **Verify Position** when playing against
  Otter. Flipping changes only the view, not the player's color, the side
  to move, or the recorded notation.
- [ ] **Remember settings between games and app launches.** Start with
  **Speak Otter’s moves**: it is saved with the current game but is not
  restored as a new-game default. Audit the other settings, including
  notation, side, Arasan score, ratings and move variety. Test resuming a
  game separately from starting a new one after relaunch on iPhone, iPad
  and Mac. Keep recording free of engine and speech options.
- [ ] **Submit an upstream Arasan pull request.** Recheck
  [Arasan’s memory option parser](https://github.com/jdart1/arasan-chess/blob/0b3ed483ce5ec56bb2690837a802089f99cf92af/src/options.cpp#L90)
  against the latest upstream source. If still needed, validate the hash
  size before narrowing from `size_t` to `int`, cover valid and oversized
  inputs, and submit the fix to Arasan. Pick it up in ArasanEmbedded on
  a subsequent upstream refresh.

## Learning and Practice

- **Explain SAN.** After an answer, explain each part of the canonical
  notation. For example, `Raxd1+` specifies the a-file rook, a capture on d1,
  and check. This needs no engine analysis.
- **Practice mistake patterns.** Let learners start an explainable session
  targeting the notation features they miss, using the existing real-game
  material and side-specific practice flow.
- **Saved practice presets.** Name and reuse combinations of direction,
  perspective, answer method, phase, and length. Keep Start Practice direct.
- **App Shortcuts.** Use App Intents to start the current configuration or a
  saved preset from Shortcuts or Spotlight, without a separate configuration
  system or remote service.
- **Timed fluency challenges.** Keep this optional and store personal bests
  privately. Separate comparison categories by time limit, direction, answer
  method, perspective, and phase. Score first-try correct exercises, not
  revealed answers. Count only time when the learner can respond, not move
  animations, permissions, or pauses. No public leaderboard.

## Personal Library

- **Personal-game organization and export.** Consider favorites, tags, editable
  metadata, and bulk export/delete for personal games. Keep the curated
  bundled catalog read-only.

## iCloud Refresh

Consider a user-initiated check once experience shows where automatic
synchronization is insufficient. Request and observe downloads for the
existing ubiquitous documents, preserve the app's version and active-session
safeguards, and report what actually happened. The receiving device cannot
force another device to upload or guarantee immediate delivery. A refresh
should not imply a redesign of storage.

## Deferred: Voice Input

An early prototype often misheard spoken chess moves. Revisit voice input
only when tests show that on-device speech recognition can reliably handle
natural chess phrases.

A future design would use explicit push-to-talk and confirmation, resolve
notation or natural-language move intent against legal moves, and never count
recognition errors or ambiguity as scored attempts. It must work on-device,
without retaining audio or offering a server fallback.
