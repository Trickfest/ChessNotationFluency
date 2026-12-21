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

## Record a Game

- **Future — Transcribe a Game.** Consider a separate workflow for pasting
  and repairing an incomplete scoresheet. Keep it off the live keypad.
  See the [recording guide](../README.md#editing-a-recording) for current
  corrections and annotations.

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
