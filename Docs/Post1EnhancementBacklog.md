# Enhancement Backlog

This is the single list of future product work. The 2.0 section records agreed
requirements, not shipped features. Later sections are proposals. Keep normal
practice focused, the app free and usable offline without an account, and
personal data private.

## 2.0: Play & Record

Practice on an ordinary physical chessboard without a smart board. Read the
opponent's move, play it on the physical board, and enter your reply in
Standard Algebraic Notation (SAN). The same experience supports players
visualizing the position without a board. In a casual game against another
person, use the app as an electronic scoresheet instead.

**Status:** Integrated on the private 2.0 branch for owner review on iPhone,
iPad and Apple silicon Mac. The [isolated test host](PlayAndRecord.md)
remains available. The combined app is AGPL-3.0-only; 1.x remains
engine-free and MIT licensed. [Source and channel review](EngineLicensing.md)
is still required before binary distribution.
See the [architecture](PlayAndRecordArchitecture.md) for integration boundaries
and the decisions to verify before distribution.

### Two ways to play

Keep **Start Practice** the primary one-tap action on Home. Add a secondary
**Play & Record** entry with two choices. Labels and layout are provisional.

| | Play Against Maia | Record a Game |
| --- | --- | --- |
| Players | Human vs. **Maia-3 only**. No older Maia version or substitute opponent. Choose White, Black or Random. | Two humans. Enter both sides' moves from the standard starting position. |
| Input | Submit SAN using the existing keypad or hardware keyboard. Maia plays first if the user is Black. | Type SAN or move pieces on the board; both update the same scoresheet. |
| Board | Hidden during normal play. **Verify Position** temporarily shows a read-only board from the player's side with the last move highlighted. | Available for entry or checking the position. |
| Assistance | Optional spoken replies and Stockfish evaluation. | No engine, evaluation, hints or suggested moves. For casual play, not a tournament aid. |
| Finish | Resign, claim an available draw, or finish by the rules. Offer a rematch. | Enter the result, including a draw by agreement. |

### Playing by notation

- Show a numbered, scrollable White/Black move list, whose turn it is, and
  Maia's latest SAN large enough to read beside a chessboard. Keep it visible
  while entering the reply. Never require a second tap to acknowledge it.
- Offer configurable Maia strength as a modeled human rating, not a guaranteed
  playing strength. Maia chooses every opponent move. Stockfish never selects,
  filters or improves Maia's moves. If Maia is unavailable, preserve the
  position and offer a retry rather than switching opponents.
- Keep matching ratings and Normal variety as defaults. Offer a separate
  player rating and Predictable or Varied replies under Advanced Options.
  Remember these choices on this device, not in the synchronized profile.
- Offer **Off**, **On Demand** and **Live** Stockfish evaluation. Show the
  score for the current position with an explicit perspective, not a best
  move. Ignore stale results after a move or correction. Evaluation failure
  must not stop a game.
- Optionally speak Maia's reply using on-device speech synthesis, with a
  repeat action. For example, announce `Nf6` as “Knight to f6.” Preserve
  captures, disambiguation, promotion, castling, check and mate. Retain
  visible SAN, coordinate with VoiceOver and require no microphone.

### Shared rules, recovery and storage

- Both modes are untimed. Validate each move against the actual position with
  SwiftChessTools. Record canonical SAN regardless of entry method. **Strict**
  requires exact SAN. **Relaxed** accepts an omitted check or mate suffix
  when the move is uniquely legal and restores it in the scoresheet. Never
  guess between pieces. On illegal or ambiguous input, explain the problem,
  leave the text editable and do not advance. Keep normal practice grading
  unchanged.
- Let players inspect previous positions without changing the game. If the
  physical board is wrong, simply correct it. If the notation is wrong, let
  them return to an earlier position and confirm before replacing later moves.
  **Take Back** against Maia removes the player's last move and any reply;
  cancel a pending reply. In the recorder, support single-move undo and redo.
- Autosave the game on this device after each accepted move or correction.
  Pause, resume after relaunch and explicitly abandon. Restore the exact
  recorded line, side to move, result and settings; never resample a recorded
  reply. No synchronization of games in progress. Keep drafts separate from
  practice history and Reset Statistics.
- Offer PGN export and an explicit **Save to Library** for completed games
  so they can become practice material. Explain that a saved personal Library
  copy uses the existing private storage and may sync via iCloud. Do not
  automatically promote a local game into the synced Library. Playing or
  recording a game does not count as completing notation exercises.
- Run locally with no server-side play or analysis. Bundle both models. Play must work
  offline immediately after installation. Practice and recording must not need
  engine files. No clocks, smart-board integration or speech recognition.

### Acceptance examples

1. Play both colors on an ordinary board without ever showing the app board.
   Repeat a spoken move. Verify Position, step back and return to the same
   game without changing it.
2. After `1. e4 e5 2. Bc4 Nc6 3. Qh5 Nf6`, enter `Qxf7`. Strict requests
   the mate suffix; Relaxed records `Qxf7#` and ends the game without a reply.
3. After `1. e4 e5`, physically play `Nf3` but enter the legal `Nc3`. Take
   it back before and after Maia replies. Correct to `Nf3`; verify no obsolete
   move, speech or score survives.
4. Record both colors offline, alternating board and SAN. Correct a move,
   quit, resume, finish, export and replay the PGN. Verify the result and
   position match, no engine ran and practice statistics did not change.
5. Find the engine and model licenses in Settings while offline. For a published build,
   follow the source link and confirm it identifies the exact installed build.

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

The Debug-only experiment on `branch/voice-integration` found that recognition
was not reliable enough for natural chess input. The prototype and its full
design notes remain in that branch, not in the product. Revisit only with
evidence of better on-device recognition.

A future design would use explicit push-to-talk and confirmation, resolve
notation or natural-language move intent against legal moves, and never count
recognition errors or ambiguity as scored attempts. It must work on-device,
without retaining audio or offering a server fallback.
