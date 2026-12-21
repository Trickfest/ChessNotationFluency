# Play & Record architecture for CNF 2.2

Home keeps **Start Practice** first. **Play & Record** opens a separate,
untimed scoresheet. A player can enter SAN against Otter without seeing a
board, or two people can record a casual game. Recording and ordinary
practice never start an engine. See the [user journey](InformationArchitecture.md#play--record-journey),
[visual rules](DesignSystem.md#play--record) and [device checks](Validation.md#play--record-product-review).

## Build and platform boundaries

Use the [workspace](../ChessNotationFluency.xcworkspace) and [quick start](../README.md#quick-start)
for both schemes. The workspace provides a single local SwiftChessTools
(v1.8.0) to CNF, its training framework, the test host and Otter. Use the
pinned SwiftPM packages below; the local SwiftChessTools dependency is not
pinned by the lockfiles.

| Dependency | Version | Git revision |
| --- | --- | --- |
| [OtterEmbedded](https://github.com/Trickfest/OtterEmbedded) | 1.0.0 | `fe922c6404aff1ee8f505866527f2899e0273e56` |
| [ArasanEmbedded](https://github.com/Trickfest/ArasanEmbedded) | 1.8.1 | `e6c8b3d915a3ab51834091adb195449fe6439b74` |

ArasanEmbedded 1.8.1 uses the complete bundled network path even when
the app or an enclosing folder contains spaces. The version-11 network
and its checksum are unchanged. Keep all three package locks, both Xcode
projects and the [runtime staging pins](../Scripts/AppleRuntime/workspace.py)
in sync when upgrading.

Otter uses checksum-pinned ONNX Runtime 1.24.2 for development. The
[distribution workspace](AppleRuntime.md) builds the same runtime version
from source with only the CPU provider used by Otter. Both targets require
arm64 and OS 26 or later. Verify packaging, notices, privacy manifests,
signing, sandbox and entitlements separately before distribution.

## Integration boundaries

| Owner | Responsibility |
| --- | --- |
| [FluencyAppModel](../ChessNotationFluencyApp/FluencyAppModel.swift) and [AppFoundationView](../ChessNotationFluencyApp/AppFoundationView.swift) | Gate entry from browsing, own one controller across layout changes, forward scene and memory events, and provide the explicit Library copy operation. |
| [Product views](../ChessNotationFluencyApp/PlayAndRecord/) | Setup, keypad, moves, review, game options, PGN export and confirmation UI. The app and [isolated host](PlayAndRecord.md) have different views and storage identities. |
| [PlayController](../PlayAndRecord/PlayController.swift) | Serialize user actions on the main actor, wait for persistence, publish state, manage the review cursor and coordinate effects. |
| [GameSheet](../PlayAndRecord/Core/GameSheet.swift) and [Notation](../PlayAndRecord/Core/Notation.swift) | Apply commands to a candidate value, validate legal play and results, produce canonical notation and PGN. No UI or scoring of practice attempts. |
| [GameStore](../PlayAndRecord/Core/GameStore.swift) | Serialize local writes, compare revisions and recover the saved line. No profile or iCloud access. |
| [Adapters](../PlayAndRecord/Engines/) | Otter chooses moves, Arasan computes an optional score, system speech reads replies. None owns the game. |

The production app compiles the shared files with `CNF_PRODUCT`. The
[training engine](../ChessNotationFluencyCore/TrainingSessionEngine.swift)
stays in the engine-free practice framework. [SANInputState](../ChessNotationFluencyCore/SANInputState.swift)
and the [keypad](../ChessNotationFluencyApp/FixedSANResponseKeypad.swift)
are shared input tools. **Play Move** and **Record Move** do not call
**Check Answer**. Review uses a separate buffer for corrections.

First use defaults to Random (resolved once on start), Relaxed SAN, Otter 1600–1699,
matching player rating, Balanced variety, speech and score off. The latest
reply stays visible without an acknowledgement tap. Verify Position opens a
read-only board initially from the human's side, with the last move highlighted.
Recording also accepts board attempts, including a promotion choice. Its board
starts with White at the bottom. Flip Board changes the view for this game,
including Verify Position. Its optional snapshot flag defaults to unflipped
for 2.0 saves. A flip keeps the cursor, entry draft, legal line, redo moves
and actual player colors intact; it neither requests a move nor alters PGN.

## One game, one line

A `GameSheet` starts at the standard position. Its ChessCore `GameTimeline`
is the accepted line. One ply is one player's move. The sheet caches the
current position and status; it does not store a second history of boards,
SAN strings or engine suggestions.

### Accepting a move

1. `PlayController` checks the live state, pending operations and turn.
   A reviewed position cannot accept a normal move.
2. `EntryStyle.resolve` compares the token with canonical SAN for legal
   moves in the **pre-move** position. The general PGN parser accepts
   spellings that are not valid here. Strict requires equality. Relaxed
   also accepts omission of one final `+` or `#`. Wrong suffixes, castling
   zeros, wrong case, missing captures, ambiguous origins and missing
   promotions are rejected. Invalid input stays editable.
3. `GameSheet.applying` creates a candidate. Board and Otter moves go
   through the same legal-move check. Use the full line to reconstruct
   repetition, draw claims and forced endings, not just the diagram.
4. Save against the previous revision. Only after a successful write can
   the controller publish the new line, clear the submitted text, announce
   a reply or start new work. A failed write cannot advance the live game.

A position with legal moves can still be a forced draw. Check the outcome
during play and recovery. Mate, stalemate, insufficient material, dead
position, fivefold repetition and the 75-move rule take precedence over
declared results. Otter automatically takes a threefold or 50-move claim
on its turn; humans decide for themselves. The recorder can also declare
a winner or draw by agreement. Abandoning the slot is not resignation.

### Review and correction

| Action | Effect |
| --- | --- |
| Inspect a move / Verify Position | A separate cursor selects the position to display without changing the live line. Suppress new requests while reviewing. Return to Live restores the same input and turn. |
| Take Back vs. Otter | Cancel pending work. Remove the last human move and any subsequent Otter reply together. If playing Black, keep Otter's opening move. Disable before the first human move. |
| Undo / Redo in Record | Remove or restore one ply, including its resulting status. Preserve redo across relaunch. Confirm before a different move discards the forward line. |
| Correct in Record | Start one half-move before the selected move. Review the replayed line and explicitly save it. Insert Before, Delete and Replace From Here are separate draft operations. |
| Annotate in Record | Save a single mark immediately with its own revision-bound undo. Inside a draft, keep marks and undo operations in memory. |
| Correct in Otter | Choose a position on the human's turn. Validate the replacement and confirm before discarding the continuation and superseded result. |
| Finish / rematch | Stop engine work. Keep the final line available for inspection, export and explicit Library save. A rematch starts a distinct game, not another branch in the old one. |

Entering history while Otter is pending invalidates the pending request. On
return, request a reply only if one is still owed. The controller rejects
corrections while a write is pending. A physical-board mismatch alone requires
no edit. Correcting a recorded ending is explicit; never mutate a previously
exported PGN or saved Library copy.

For example, after `1. e4 e5` the player moves a knight to f3 on the
physical board but types the legal `Nc3`. Take Back returns to `1…e5` whether
Otter is thinking or has already replied. Entering `Nf3` creates a new
revision. Even though the move count matches, the old response cannot
appear, be spoken or supply the new score.

### Editing a recording

The controller owns a temporary [RecordingEditor](../PlayAndRecord/RecordingEditor.swift)
for one game ID and revision. Its notation buffer, input mode and perspective
are independent of the live sheet. The board and notation field share one
preview from the preceding position. A preview uses the current Strict or
Relaxed entry policy. Clearing the selection returns to that position.
Normal submissions, persistent flips and setup changes are unavailable
while editing. Rotation or a scene transition can keep the draft in memory.
After termination, only a complete committed revision can be recovered.

[RecordingDraft](../PlayAndRecord/Core/RecordingDraft.swift) keeps each
entry's identity, original ply if any, side, piece kind, coordinate move,
promotion, display SAN and optional mark. It checks the original move in
each new position. A missing turn, a different piece on the source square,
an illegal move or a forced ending stops replay. Only the valid prefix goes
into a timeline. The scoresheet shows the first problem and every waiting
move in order. The empty turn is a display cell. It never becomes a move.
Revisit opens the most recent earlier changed move still present. Undo Edit
restores one prior draft state. A repair replays the line again.
Returning to an earlier version of the same move restores its last mark.
Reinsertion only restores a deleted move’s identity when the move, player,
piece and neighboring entries match. A promotion change can require
explicit repair of a later move even when both squares are unchanged.

Replay derives canonical SAN, opening matches, position history, draw
claims and status. A forced result overrides a manual ending. For an
eligible declaration ask whether to retain it or reopen. Show when a
claim has expired. An unchanged line with unchanged marks needs no save.
An empty or blocked draft cannot be committed. A changed line clears
redo only on successful Save Changes, after showing the losses. A mark-only
change preserves the position, result, redo, live input and board orientation.

The final candidate is validated again against the starting revision and
written once. A recoverable failure keeps the draft and exact candidate.
A conflicting revision requires discarding the stale change and explicitly
reloading. Multiple stores in the same process serialize the comparison
and atomic replacement, including recovery. Standalone mark undo checks
the game ID, revision and selected move before restoring just the old mark.

## Engine and speech lifecycle

Each move or score request has a unique ID, game revision (game ID and
sequence number) and ply. The controller waits for pending saves and checks
that the request still belongs to the live game before accepting an output.
A repeated position or identical move number is not identity.

- Moving, correcting or entering review invalidates outstanding requests,
  stops speech and clears the score. Late output is ignored. A settings-only
  save updates the surviving request's revision without resampling Otter.
- Pausing, leaving or going inactive releases services. A write already
  underway can finish, but returning does not replay old speech. New work
  awaits asynchronous teardown. On an iOS memory warning the controller
  releases both engines and offers retry for work still needed.
- Recording creates no engine or speech service. Neither entering practice
  nor recording depends on successful model initialization.

### Otter: moves only

One lazy `OtterEngine` serves successive predictions. Pass the complete
accepted coordinate line from the standard position. Otter uses the latest
20 plies for history, normalizes the side to move and samples a legal move.
The fixed Rapid 10+0 context, with half the clock remaining, is an input to
the network only. There is no timer, delay or clock UI.

The active rating always belongs to Otter; the opponent rating is the
human's, even when the human plays Black. Both have eleven bands: below
1100, nine 100-point ranges from 1100–1199 to 1900–1999, and 2000+.
They are model inputs, not guaranteed Elo strengths. Matching follows
Otter's band without erasing the player's last independent choice.
Consistent, Balanced and Adventurous sample the same legal policy at temperatures
0.8, 1.0 and 1.2 respectively. Neither Arasan, tablebases nor opening names
take part in choosing a move.

Keep Advanced Options collapsed by default and out of recording. Apply
midgame changes on the player's turn to the next prediction without reloading
the model. Cancel discards the draft. Never resample a pending reply.

Recheck legality and persist exactly one reply. If preparation or prediction
fails, or no legal reply is returned in an ongoing position, preserve the
game and offer Retry or Take Back. The native operation may finish after
cancellation: drain it before unloading. Never start two model loads at once.

### Arasan: optional score only

One process-wide `ArasanEvaluator` serializes access to the in-process
wrapper on a background queue. Off is the default. On Demand searches for
up to 3 seconds per request and Live for 1 second per position. Coalesce
rapid changes while Otter is responding. The engine uses one thread, full
strength, a 16 MiB hash, one principal variation and no opening book.
See the [500-position comparison](Evaluation.md) for the search budgets
and the limits of interpreting small advantages.

- Send trusted positions and coordinate moves through ChessUCI. Replay
  from the root to preserve history. Beyond 512 plies, start immediately
  before the last capture or pawn move to bound Arasan's repetition buffer.
- Probe the verified [Syzygy selection](../BundledContent/README.md#play--record-endgames)
  only on eligible positions. Arasan's `eval` command returns an explicit
  root result and can flip its internal board. Set the position anew before
  every operation. Never infer an exact outcome from search hits or score size.
  Interpret results relative to the side to move, treating cursed wins and
  blessed losses as draws with the 50-move rule. A bare FEN or castling in
  the reversible suffix can leave the engine clock unreliable: withhold
  the tablebase label when the counter cannot be reconstructed.
- If coverage or verification is missing, use normal evaluation. Only
  unbounded main-line scores are eligible. Convert to White's perspective
  and name the mating side. Never expose moves, arrows or analysis lines.
  At a terminal position display the game result, not an engine estimate.
- On cancellation send UCI `stop` and drain through `bestmove` before
  reusing the session. Never play that move. A 12-second protocol timeout
  retires the session. Neither failure nor cleanup blocks entry or a reply.

### Spoken replies

Use [AVSpeechSynthesizer](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer/)
with an available local voice, no microphone or recognition. Speak a saved
Otter reply once, including a final mating move, with a Repeat action for the
latest valid reply. Derive the phrase from the prior position, move and SAN;
include captures, disambiguation, castling, promotion and check/mate. Keep
the SAN visible if speech is unavailable. When VoiceOver is active use one
announcement path, not two competing voices. Keep Watch & Write's existing
answer-hiding narration separate.

## Model delivery

| Package | Resource | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| OtterEmbedded | `model_fp16.onnx` | 30,880,660 | `d9067fafb23f13f12eb92683ca412eda6e6b8ea3b09f3fb9b504404871014536` |
| ArasanEmbedded | `arasanv11-20261205.nnue` | 35,217,152 | `8c0299586f84a3366cbc7e1dd302fcc4faa9f3b238cee3aa5651f6e25400c635` |

The networks ship as SwiftPM resources. Otter verifies its model before
starting inference. The app verifies Arasan's network before initialization.
Keep both resources read-only. Failure to load Otter allows retry without
losing the game. Failure to load Arasan affects only the optional score.

[Bundled content](../BundledContent/README.md) adds 50,577,152 bytes of
tablebases and 433,293 bytes of opening data. Together these four inputs
total **117,108,257 bytes** uncompressed. This excludes runtime code, other
resources and package overhead; it is not a download or memory estimate.
Verify a built app with `bash Scripts/verify-play-bundle.sh <app-path>`.
No runtime download, connection or account is required.

### Offline openings

[OpeningIndex](../PlayAndRecord/Core/OpeningIndex.swift) matches the
position, not a sequence of moves. It ignores counters, canonicalizes
castling rights and retains an en passant square only for a legal capture.
The sheet caches matches by ply. Review finds the latest match at or before
the cursor; unknown continuations keep the last name. Truncation removes
future matches and replay rebuilds the cache, so new games, corrections,
takebacks and redo never depend on an exported label. Both modes use the
same lookup. Write `ECO` and the full `Opening` name when identified.

## Persistence, recovery and export

Both modes share **one local game slot**, including a finished game until
the player replaces or abandons it. Setup offers Resume Game or View Result.
Before New Game, Rematch or Abandon would replace it, offer a way back and
confirm any loss. Never overwrite silently. A device-local save is not a
second iCloud profile.

| Durable snapshot in private Application Support | Reconstructed or transient |
| --- | --- |
| Schema version, payload digest, game ID, increasing revision, mode, creation date | PGN tags, display rows, selected historical ply, board perspective derived from mode and flip flag |
| Coordinate moves with promotion, redo line, optional marks, declared ending, result, pause and flip flags | Starting position (always standard), current position, repetition counts, legal moves, SAN and side to move |
| Resolved color, both ratings, matching preference, move variety, entry style, score and speech choices, model identity for Otter games | Loaded engines, resource paths, task IDs, draft text, audio and score output |

The slot leaves practice profiles alone. Local `game-defaults.json` stores the
last started mode, side selection (including Random), Otter settings, speech
and score, and separate notation styles and recorder entry choice. A rematch
switches the actual color, not the side preference. Only the started mode's
options or an accepted in-game change update these defaults, after a successful
game save. Canceled drafts and abandoned games do not reset them. Resuming
always uses the saved game, never a preferences file. A 2.0 install can supply
its existing ratings and variety from `otter-settings.json` until the first
new defaults are saved. Older recordings without an entry choice open in
notation. Invalid preferences fall back to factory settings without affecting
scoresheet recovery.

The Play & Record keypad toggle uses device-local display storage, not a
game revision. Without a hardware keyboard the touch keypad is always shown,
regardless of that choice. Practice keeps its own input behavior.

Version 1 keeps its coordinate arrays. The optional annotations array
contains one-based ply and numeric glyph pairs in the concatenation of
played moves and redo. Older snapshots omit it. Reject unknown glyphs,
out-of-range or duplicate plies and annotations in Otter games. Undo and
redo shift the boundary without detaching marks. A new continuation retires
marks on the discarded suffix. The review hint remembers at most three
recording IDs and their dismissal state in local preferences.

- `GameStore` serializes writes under `Application Support/PlayAndRecord/Games`,
  outside profile and imported-game storage. The current file is `game.json`;
  `previous.json` is only for recovery within the same game.
  Store versioned JSON with coordinate strings such as `e2e4` and `e7e8q`,
  not serialized Swift package objects. Mark a game with a stable ID even
  if the same people play the same opening twice.
  Guard by game ID and expected revision; serialize changes across scenes.
  Save at creation and on every move, correction, result, setting, flip or pause.
  Stage a complete, validated snapshot and replace atomically. Retain a last
  known good generation for recovery. Confirmed abandonment must retire both
  generations; a previous game must never reappear after replacement.
- While saving, do not accept another submit. On failure keep the previous
  state, pending candidate and editable input; offer Retry or Discard Change.
  Retrying a failed Otter save commits the **same** candidate, not a new sample.
  If interrupted, use only a complete committed revision. Corrupt or newer
  formats must not be silently reset; preserve the original and offer recovery
  if a compatible previous revision exists. Never silently resume a different game.
- On relaunch offer resume, never auto-play behind Home. Validate by legal
  replay from the root, check the result and the redo continuation, and
  rebuild the current turn. If the last saved move was human and a reply is
  due, request one on resume. If the reply is saved, show it unchanged.
  Finished games, review and recorder recovery need no engine files.
- Scoresheets never sync, contribute to Progress or get cleared by Reset
  Statistics. Ordinary device backup is distinct from app-managed
  synchronization. Review [privacy disclosures](Privacy.md) before release.

### From game to PGN

Use [PGNSerializer](https://github.com/Trickfest/SwiftChessTools/blob/v1.8.0/Sources/ChessCore/PGNSerializer.swift)
with the accepted line, consistent result and stable standard tags. Human
players are labeled White or Black; no names are inferred from an account.
Preserve the original date across retries. No engine lines, private identifiers
or redo moves. Verify export by parsing and replaying it. A literal PGN
result can preserve a resignation or agreement; the local record also keeps
the reason.

Encode recorded marks as numeric annotation glyphs 1 through 6 in the order
`!`, `?`, `!!`, `??`, `!?` and `?!`. Verify the moves, glyphs and result after parsing.
Export PGN, Copy PGN for recordings and Save to Library all use the same
[verified document](../PlayAndRecord/ScoresheetPGN.swift) tied to the
current revision. Only Copy PGN writes text
to the system clipboard. Export never imports. A Library copy can sync via
the existing private iCloud storage. Use the same validated
[importer](../ChessNotationFluencyCore/ImportedGameLibrary.swift) and
[document store](../ChessNotationFluencyCore/ImportedGameDocumentStore.swift)
as Import PGN, including normalized-PGN duplicate detection, deletion
generations and explicit reimport. Do not write the folder directly.

Use the app's existing mutation guard. If a profile/account change is pending,
defer the copy until browsing has reconciled storage and the user confirms
the destination. Never queue an invisible future import. Report added,
duplicate, unavailable and failure distinctly. Preserve the local game in
all cases. The importer rejects empty games; do not offer a Library copy
for a zero-move result.

## Test boundaries

The [isolated project](PlayAndRecord.md) provides the macOS test host for
the shared files. Its own UI, measurements and test identity never ship
inside CNF. The app project compiles the shared sources into the app target
with `CNF_PRODUCT`, not into ChessNotationFluencyCore. Exercise real routing,
responder teardown, saving, quitting and Library copying in the product UI
tests. Use the [validation checklist](Validation.md) for integrated hardware
checks. Host results are not evidence for a production binary.
