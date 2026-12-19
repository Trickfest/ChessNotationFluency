# Enhancement Backlog

Use this single list for proposed features, fixes and polish. These ideas
are not release commitments. Keep practice focused, the app free and usable
offline, and personal data private.

For current Play & Record behavior, see the [user journey](InformationArchitecture.md#play--record-journey)
and [architecture](PlayAndRecordArchitecture.md). Its [device checks](Validation.md#play--record-product-review)
are separate from this backlog.

## After CNF 2.1

- [ ] **Submit an upstream Arasan pull request.** Recheck
  [Arasan’s memory option parser](https://github.com/jdart1/arasan-chess/blob/fd331c42be02a5b62d6c75c40a85a89abbe4e00d/src/options.cpp#L90)
  against the latest upstream source. If still needed, validate the hash
  size before narrowing from `size_t` to `int`, cover valid and oversized
  inputs, and submit the fix to Arasan. Pick it up in ArasanEmbedded on
  a subsequent upstream refresh.

## Record a Game — deferred scoresheet corrections

**Unscheduled.** A player can record a legal but mistaken move and only
notice several turns later. Let them fix it without retyping the rest of
the game. This idea came from reviewing [ChessNotate](https://chessnotate.app/support/).
Keep live recording engine-free, preserve Strict
and Relaxed SAN validation, and leave practice and Play Against Otter alone.

### First priority — correct one move

- [ ] **Correct Move.** From the position before the mistake, enter the
  replacement on the board or in SAN. Preview the old and new moves and
  replay the remaining moves in order. Keep **Replace From Here** as a
  separate choice that confirms which continuation will be discarded.
- [ ] **Handle conflicts.** Stop at the first illegal move or forced ending.
  Flag the problem, keep the remaining moves visible in the draft and
  replay them after each fix. Never silently skip a move. Keep unresolved
  moves out of the saved game, redo history and PGN.
- [ ] **Protect the original.** Commit only a legal, confirmed edit after
  the save succeeds. Cancel or a failed save must preserve the original
  game, result and redo history. Recompute SAN, opening, ECO and game
  status on replay. Leave earlier exports and Library copies untouched.

Start with the two replay tests below in `PlayAndRecordTests` for
[GameSheet](../PlayAndRecord/Core/GameSheet.swift) and its ChessCore
`GameTimeline`. Then connect [position review](../ChessNotationFluencyApp/PlayAndRecord/PositionReview.swift)
to the existing [confirmation and save flow](PlayAndRecordArchitecture.md#review-and-correction).
Check both input methods and relaunch in the [product app](Validation.md#play--record-product-review).

1. Record `1. e4 e5 2. Nc3 Nc6 3. Bb5 a6 4. Ba4 Nf6`. Live entry must
   reject `5. O-O` because the knight is still on g1. Correct `2. Nc3` to
   `2. Nf3`. All five later half-moves should survive. Enter `5. O-O`
   again and continue with `5...Be7 6. Re1 b5 7. Bb3 d6`. Declare a draw.
   Verify the full line, draw and ECO C88 after relaunch and in the PGN.
2. In that legal line, preview changing `2. Nf3` back to `2. Nc3`.
   Flag `5. O-O` and retain everything through `7...d6` for repair.
   Verify that restoring `Nf3` clears the conflict and that canceling
   leaves the saved game intact.

### Later options

- **Medium — insert or delete a move.** Reuse the draft to repair a gap
  or extra move. Try removing and reinserting `3...a6` in the example.
- **Medium — Copy PGN.** Copy the same text as Export PGN alongside the
  existing export and Save to Library actions for a finished game.
- **Low — optional annotations.** Support `!`, `!!`, `?`, `??`, `!?` and `?!`
  without changing SAN validation.
- **Future — Transcribe a Game.** Consider a separate workflow for pasting
  and repairing an incomplete scoresheet. Keep it off the live keypad.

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
