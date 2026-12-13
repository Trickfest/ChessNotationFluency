# Play & Record: CNF 2.0 architecture

Home keeps **Start Practice** first. **Play & Record** opens a separate,
untimed scoresheet. A player can enter SAN against Maia-3 without seeing a
board, or two people can record a casual game. Recording and ordinary
practice never start an engine. See the [user journey](InformationArchitecture.md#play--record-journey),
[visual rules](DesignSystem.md#play--record) and [device checks](Validation.md#play--record-product-review).

## Replacement design (not linked in build 9)

Preserve build 9 on main as the comparison point. The private
`branch/otter-arasan` branch records the following design; the implementation
sections below still describe Maia and Stockfish until the switch is complete.

- Use **OtterEmbedded** as the sole opponent. Supply the initial position,
  played moves, Otter's rating and the player's rating separately. Start
  with matching 1600–1699 bands, normal temperature (1.0), and allow 0.8
  and 1.2. Use up to 20 plies of history and fixed Rapid 10+0, half-time
  context for prediction only. The game has no timer. Bundle the verified
  model in the app; never fetch weights during play.
- Use **ArasanEmbedded** only for optional evaluation. Keep Off (default),
  On Demand and Live. Supply local Syzygy WDL and DTZ data for up to four
  pieces plus KRPvKR, KQRvKR, KRRvKR, KRBvKR and KRNvKR (about 51 MB).
  Only mark a result exact when the current position was successfully
  probed. Missing coverage must still permit normal evaluation.
- Identify openings offline using the Lichess opening data, retaining the
  last matching position and recomputing after undo. Do not let opening
  names, tablebases or evaluations influence Otter's choice.
- Keep scoresheet input, speech, optional board and PGN export independent
  of either engine. Recording and practice remain engine-free. No migration
  of private prototype games or engine preferences is required; this is
  not a reason to discard data from public 1.x installs.

The package is developed and verified independently first. Integration,
new resources and the [license transition](EngineLicensing.md) are separate
work. No publication or distribution is implied by this design.

## Build and platform boundaries

Use the [workspace](../ChessNotationFluency.xcworkspace) and [quick start](../README.md#quick-start)
for both schemes. The workspace supplies one local SwiftChessTools to the
app, training framework, test host and Maia. StockfishEmbedded is also a
local package. SwiftPM resolves MaiaEmbedded (not MaiaUCI) and the ONNX
Runtime artifact. The Maia sibling supplies only the model file to Xcode.
A lockfile does not pin local packages; compare each sibling to the
[exact input revisions](EngineLicensing.md#exact-inputs-for-the-local-20-build).

For a [source-package rebuild](SourceInputs.md#native-source-rebuild), the
recipe makes a separate working copy, connects it to the included Maia
sources and builds the native runtime locally. Never replace the development
workspace or publish a binary built with a different runtime recipe.

Both targets require arm64 and OS 26 or later. On Mac the runtime is
arm64-only and the Stockfish package uses NEON; this is a link-time
constraint, not a feature that can be switched off on Intel. Check
[last-compatible version settings](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/make-a-version-unavailable-for-download/)
before making any promise about Intel downloads. Check signing, sandbox,
user-selected PGN read/write and private iCloud entitlements separately
in the production archives.

## Integration boundaries

| Owner | Responsibility |
| --- | --- |
| [FluencyAppModel](../ChessNotationFluencyApp/FluencyAppModel.swift) and [AppFoundationView](../ChessNotationFluencyApp/AppFoundationView.swift) | Gate entry from browsing, own one controller across layout changes, forward scene and memory events, and provide the explicit Library copy operation. |
| [Product views](../ChessNotationFluencyApp/PlayAndRecord/) | Setup, keypad, moves, review, game options, PGN export and confirmation UI. The app and [isolated host](PlayAndRecord.md) have different views and storage identities. |
| [PlayController](../PlayAndRecord/PlayController.swift) | Serialize user actions on the main actor, wait for persistence, publish state, manage the review cursor and coordinate effects. |
| [GameSheet](../PlayAndRecord/Core/GameSheet.swift) and [Notation](../PlayAndRecord/Core/Notation.swift) | Apply commands to a candidate value, validate legal play and results, produce canonical notation and PGN. No UI or scoring of practice attempts. |
| [GameStore](../PlayAndRecord/Core/GameStore.swift) | Serialize local writes, compare revisions and recover the saved line. No profile or iCloud access. |
| [Adapters](../PlayAndRecord/Engines/) | Maia chooses moves, Stockfish computes an optional score, system speech reads replies. None owns the game. |

The production app compiles the shared files with `CNF_PRODUCT`. The
[training engine](../ChessNotationFluencyCore/TrainingSessionEngine.swift)
stays in the engine-free practice framework. [SANInputState](../ChessNotationFluencyCore/SANInputState.swift)
and the [keypad](../ChessNotationFluencyApp/FixedSANResponseKeypad.swift)
are shared input tools. **Play Move** and **Record Move** do not call
**Check Answer**. Review uses a separate buffer for corrections.

Setup defaults to Random (resolved once on start), Relaxed SAN, Maia 1600,
matching player rating, Normal variety, speech and score off. The latest
reply stays visible without an acknowledgement tap. Verify Position opens a
read-only board from the human's side, with the last move highlighted.
Recording also accepts board attempts, including a promotion choice.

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
3. `GameSheet.applying` creates a candidate. Board and Maia moves go
   through the same legal-move check. Use the full line to reconstruct
   repetition, draw claims and forced endings, not just the diagram.
4. Save against the previous revision. Only after a successful write can
   the controller publish the new line, clear the submitted text, announce
   a reply or start new work. A failed write cannot advance the live game.

A position with legal moves can still be a forced draw. Check the outcome
during play and recovery. Mate, stalemate, insufficient material, dead
position, fivefold repetition and the 75-move rule take precedence over
declared results. Maia automatically takes a threefold or 50-move claim
on its turn; humans decide for themselves. The recorder can also declare
a winner or draw by agreement. Abandoning the slot is not resignation.

### Review and correction

| Action | Effect |
| --- | --- |
| Inspect a move / Verify Position | A separate cursor selects the position to display without changing the live line. Suppress new requests while reviewing. Return to Live restores the same input and turn. |
| Take Back vs. Maia | Cancel pending work. Remove the last human move and any subsequent Maia reply together. If playing Black, keep Maia's opening move. Disable before the first human move. |
| Undo / Redo in Record | Remove or restore one ply, including its resulting status. Preserve redo across relaunch. Confirm before a different move discards the forward line. |
| Correct from an earlier ply | Preview the affected continuation. Confirm replacement before truncating. In Maia play choose a position on the human's turn. Validate the replacement before saving; clear superseded results. |
| Finish / rematch | Stop engine work. Keep the final line available for inspection, export and explicit Library save. A rematch starts a distinct game, not another branch in the old one. |

Entering history while Maia is pending invalidates the pending request. On
return, request a reply only if one is still owed. The controller rejects
corrections while a write is pending. A physical-board mismatch alone requires
no edit. Correcting a recorded ending is explicit; never mutate a previously
exported PGN or saved Library copy.

For example, after `1. e4 e5` the player moves a knight to f3 on the
physical board but types the legal `Nc3`. Take Back returns to `1…e5` whether
Maia is thinking or has already replied. Entering `Nf3` creates a new
revision. Even though the move count matches, the old response cannot
appear, be spoken or supply the new score.

## Engine and speech lifecycle

Each move or score request has a unique ID, game revision (game ID and
sequence number) and ply. The controller waits for pending saves and checks
that the request still belongs to the live game before accepting an output.
A repeated position or identical move number is not identity.

- Moving, correcting or entering review invalidates outstanding requests,
  stops speech and clears the score. Late output is ignored. A settings-only
  save updates the surviving request's revision without resampling Maia.
- Pausing, leaving or going inactive releases services. A write already
  underway can finish, but returning does not replay old speech. New work
  awaits asynchronous teardown. On an iOS memory warning the controller
  releases both engines and offers retry for work still needed.
- Recording creates no engine or speech service. Neither entering practice
  nor recording depends on successful model initialization.

### Maia-3: moves only

Use one lazily prepared [MaiaSession](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Docs/Architecture.md)
per active game, reused across turns. Send the standard root FEN and complete
accepted coordinate history, not a snapshot of the latest board. Set
`useHistory` explicitly to true. Let the model handle side normalization and
its eight-position history window. If the human chose Black, request White's
opening move immediately after the initial save.

Use Maia’s modeled Lichess rating (600–2600 in 100-point steps, not a
guaranteed Elo) for `selfRating`, whichever color Maia plays. **Match Maia’s
rating** uses the same value for `opponentRating`. Turning it off starts at
the displayed value or restores the last custom rating. **Move variety**
controls sampling temperature: Predictable 0.8, Normal 1.0, Varied 1.2. The
full legal distribution remains eligible (Top P 1); there is no best-move
override, Stockfish filter or artificial thinking timer.

Keep Advanced Options collapsed by default and out of recording. Apply
midgame changes on the player's turn to the next prediction without reloading
the model. Cancel discards the draft. Never resample a pending reply.

Recheck legality and persist exactly one reply. If preparation or prediction
fails, or no legal reply is returned in an ongoing position, preserve the
game and offer Retry or Take Back. The native operation may finish after
cancellation: drain it before unloading. Never start two model loads at once.

### Stockfish: optional score only

Use one [SFEngine](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.1/README.md)
per process at most. It redirects process-wide C++ streams; direct Maia
does not. Keep the NNUE file available unchanged through shutdown. Use
`ChessUCI` commands from validated moves only, never raw user text.

- **Off** (default): no asset request or engine. **On Demand**: evaluate the
  live position once on request. **Live**: request a bounded score after
  each committed move, coalescing rapid changes. Prioritize Maia; skip an
  obsolete search rather than delay a reply. No continuous background search.
- Wait for `uciok`, configure one thread, a 16 MiB hash and one line, then
  wait for `readyok`. Send the root plus full move list. The 250 ms budget
  is for a search, not a player clock. Protocol reads have a 12-second
  deadline. Blocking work runs on the adapter's serial queue.
- Accept main-line exact scores only. Apply `whiteRelativeScore(sideToMove:)`
  to the **searched** side, not the human's color. Label positive scores as
  favoring White and express mate unambiguously. Never expose an engine move,
  arrows or line. Use the actual game result at a terminal position.
- To replace an active search, send UCI `stop` and drain through `bestmove`
  before issuing the next search. The terminal move is a boundary, never
  played. A readiness or search timeout invalidates the session; shut down
  off the UI actor and offer retry. Wrapper `stop()` is terminal. No score
  or service failure can block input, invalidate a move or trigger a reply.

### Spoken replies

Use [AVSpeechSynthesizer](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer/)
with an available local voice, no microphone or recognition. Speak a saved
Maia reply once, including a final mating move, with a Repeat action for the
latest valid reply. Derive the phrase from the prior position, move and SAN;
include captures, disambiguation, castling, promotion and check/mate. Keep
the SAN visible if speech is unavailable. When VoiceOver is active use one
announcement path, not two competing voices. Keep Watch & Write's existing
answer-hiding narration separate.

## Model delivery

The following local files were measured and hashed against the
[Maia manifest](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Resources/Models/maia3-79m.json)
and [Stockfish provenance](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.1/Docs/Provenance.md).
Total: **454,394,772 bytes** uncompressed. This excludes the app and runtime
and is not the App Store transfer size or the peak memory footprint.

| First use | File | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| Play Against Maia | `maia3-79m.onnx` | 316,034,244 | `3454b03ae78baa64a87b345fdb1a457265d912caec531039b074f07eda0d8010` |
| Enable evaluation | `nn-6abd563d6cfa.nnue` | 138,360,528 | `6abd563d6cfaffd0d648c21bfd0417a90984907ea824c45cf21da6d211a708df` |

**Both files are ordinary app resources**, not asset packs. Build
from the [two sibling paths](PlayAndRecord.md#developer-setup-for-a-clean-checkout).
The developer provisions the files before building. Players need no network
connection, account, download prompt, extension, shared group or hosted asset
manifest. Ship updated weights only with a matching app update.

Resolve file URLs from the running bundle at first use. MaiaSession validates
the ONNX size, SHA-256 and tensor names. Before SFEngine's native preflight,
the adapter streams and verifies the pinned NNUE length and SHA-256. Keep the
resources read-only throughout use. No model is loaded by setup or recording.
An invalid Maia file must preserve the saved game and allow retry. An invalid
NNUE must affect only the score. Verify both resources in the final product,
including an offline first launch, on every platform.

## Persistence, recovery and export

Both modes share **one local game slot**, including a finished game until
the player replaces or abandons it. Setup offers Resume Game or View Result.
Before New Game, Rematch or Abandon would replace it, offer a way back and
confirm any loss. Never overwrite silently. A device-local save is not a
second iCloud profile.

| Durable snapshot in private Application Support | Reconstructed or transient |
| --- | --- |
| Schema version, payload digest, game ID, increasing revision, mode, creation date | PGN tags, display rows, selected historical ply, board orientation |
| Coordinate moves with promotion, redo line, declared ending, result and pause flag | Starting position (always standard), current position, repetition counts, legal moves, SAN and side to move |
| Resolved color, both ratings, matching preference, move variety, entry style, score and speech choices, model identity for Maia games | Loaded engines, resource paths, task IDs, draft text, audio and score output |

Earlier 2.0 snapshots with a single rating resume with matching ratings and
Normal variety. A local `maia-settings.json` stores only the last committed
Maia choices for new games. It does not override a resumed game. A missing
or invalid preferences file uses defaults, not scoresheet recovery. Neither
recording nor abandoning a game clears those choices.

- `GameStore` serializes writes under `Application Support/PlayAndRecord`,
  outside profile and imported-game storage. The current file is `game.json`;
  `previous.json` is only for recovery within the same game.
  Store versioned JSON with coordinate strings such as `e2e4` and `e7e8q`,
  not serialized Swift package objects. Mark a game with a stable ID even
  if the same people play the same opening twice.
  Guard by game ID and expected revision; serialize changes across scenes.
  Save at creation, on every move, correction, result, setting or pause.
  Stage a complete, validated snapshot and replace atomically. Retain a last
  known good generation for recovery. Confirmed abandonment must retire both
  generations; a previous game must never reappear after replacement.
- While saving, do not accept another submit. On failure keep the previous
  state, pending candidate and editable input; offer Retry or Discard Change.
  Retrying a failed Maia save commits the **same** candidate, not a new sample.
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

Use [PGNSerializer](https://github.com/Trickfest/SwiftChessTools/blob/v1.5.0/Sources/ChessCore/PGNSerializer.swift)
with the accepted line, consistent result and stable standard tags. Human
players are labeled White or Black; no names are inferred from an account.
Preserve the original date across retries. No engine lines, private identifiers
or redo moves. Verify export by parsing and replaying it. A literal PGN
result can preserve a resignation or agreement; the local record also keeps
the reason.

Offer **Export PGN** and **Save to Library** independently for completed
games. Export never imports. Explain that saving a copy to Library can sync
via the existing private iCloud storage. Use the same validated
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
