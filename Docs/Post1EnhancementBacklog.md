# Enhancement Backlog

These are proposals, not releases or commitments. Keep normal practice calm
and focused, the app usable offline and without an account, and the learner's
profile and imported games private.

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

- **Casual game recorder.** Prototype recording from the standard starting
  position with board or typed SAN input. Validate legal moves and record
  canonical SAN; autosave drafts and support undo, redo, and result entry.
  Finished games belong in the private library and should be exportable as PGN.
  This is an electronic scoresheet, not a chess engine or tournament aid.
  Voice is not a prerequisite. Use SwiftChessTools for reusable rules,
  notation, board interaction, and PGN handling.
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
