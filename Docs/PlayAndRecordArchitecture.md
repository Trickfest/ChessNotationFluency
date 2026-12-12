# Play & Record: CNF 2.0 architecture

**Approved design · December 11, 2026.** A private, standalone
[prototype](#step-4-private-feasibility-prototype) exercises this design.
The integrated product and distribution remain future work. The [requirements](Post1EnhancementBacklog.md#20-play--record)
define what players can do. The [licensing decision](EngineLicensing.md)
covers source publication and distribution. The [current navigation contract](InformationArchitecture.md)
and [design system](DesignSystem.md) still describe 1.x.

**Recommendation:** Build one local scoresheet for both modes. In **Record a
Game**, two people supply the moves. In **Play Against Maia**, Maia-3 supplies
one side, the board stays hidden and the player enters SAN. Stockfish can
report a score but cannot choose a move. A normal practice session never
opens a scoresheet, loads a model or waits for a download.

## Agreed decisions

| Question | Recommendation | Trade-off |
| --- | --- | --- |
| Mac compatibility | Keep macOS 26 as the minimum; make 2.0 Apple silicon only. | Intel Macs retain their installed 1.x app but cannot install 2.0. |
| Engine files | Bundle both verified models with every prototype and production install. | Larger install; play and evaluate offline from first launch. |
| Local games | One resumable game at a time across both modes, with explicit export or Library save on completion. | Simple recovery; no second archive of personal games or automatic sync. |
| Initial settings | Relaxed SAN, random color resolved once, Maia 1600, speech and evaluation off. | Easy to start; allow Strict and explicit color/strength choices at setup. |
| Draw claims | Offer a claim on the human's turn; let Maia claim on its own turn. | Predictable handling without asking Stockfish whether to take a draw. |

These decisions apply to the 2.0 branch only. They do not authorize
publication or distribution.

## Development baseline

The private `branch/cnf-2.0` starts from the reviewed CNF baseline
(`a643310fe89ecb19f0366d38c7d63c5ed2ad9558` plus the
reviewed documentation). Keep `main` available for engine-free maintenance.
Bring intervening 1.x fixes forward deliberately. Keep the 1.x quick start,
targets, product version and license intact on the maintenance line.

These are the inputs for the isolated PlayAndRecord project, not 1.x.

| Input | Revision | How CNF should consume it |
| --- | --- | --- |
| [SwiftChessTools v1.5.0](https://github.com/Trickfest/SwiftChessTools/tree/v1.5.0) | `782a52d28e833cfb3471352cafc5c9d3841fd6ec` | Keep sibling `../SwiftChessTools`. Use ChessCore for rules, ChessUI for presentation and ChessUCI for Stockfish messages. |
| [MaiaEmbedded v2.2.0](https://github.com/Trickfest/MaiaEmbedded/tree/v2.2.0) | `631b167d5a2d18922346ca2b468ed6f3b41b62a4` | Exact public SwiftPM dependency. Link only the direct `MaiaEmbedded` product, not `MaiaUCI`. Package version 2.2.0 runs **Maia-3 79M**. |
| [StockfishEmbedded v1.17.0](https://github.com/Trickfest/StockfishEmbedded/tree/v1.17.0) | `0b47e66e87a01565501f0ec1f8d4dcd36b3d3ff6` | Sibling `../StockfishEmbedded`, SwiftPM `SFEngine` with external NNUE, not the legacy embedded-network targets. |

Maia's [manifest](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Package.swift)
allows SwiftChessTools from 1.4.0 within 1.x. Use the one local 1.5.0 package
for all clients. [SwiftChessDemo v1.13.0](https://github.com/Trickfest/SwiftChessDemo/tree/v1.13.0)
already resolves that arrangement: its Xcode workspace state contains one
filesystem SwiftChessTools identity and a remote Maia pin. Do not bring in
the Demo, Arasan or a second copy of ChessCore.

At the first build, inspect a fresh Xcode resolution and link map for the
app, core framework and tests. Check the remote pin in `Package.resolved`
and verify sibling commits separately; the lockfile does not pin local paths.
Fail on conflicting identities, duplicate runtime types or missing framework
slices. Document checkout revisions and the model setup for contributors.
Keep weights, downloaded frameworks, caches and signing details out of Git.

## Platform feasibility

The local 1.3.0 (6) Mac archive contains both `x86_64` and `arm64` and declares
a 26.0 minimum. [Apple's June 18, 2026 release notes](https://developer.apple.com/help/app-store-connect/release-notes/)
allow universal Mac apps with a minimum of 13 or later to drop Intel. That
makes an arm64-only update viable without raising the minimum to macOS 27.
The existing installation is not converted or erased. Keep 1.x available
where eligible; verify [last-compatible version settings](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/make-a-version-unavailable-for-download/)
before release rather than promising a fresh Intel download.

- Keep native SwiftUI on iOS/iPadOS 26+ and macOS 26+. Use arm64 devices,
  simulators and Mac builds. Target Xcode 27.1 / Swift 6 for the prototype.
- The inspected ONNX Runtime 1.24.2 XCFramework has a macOS arm64 slice only.
  Stockfish's [manifest](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.0/Package.swift)
  enables ARM NEON. Hiding a button at runtime cannot fix an Intel link.
  Preserving Intel would need an engine-free build path, architecture-specific
  linkage and extra distribution and testing work. Revisit only if required.
- Maia's package resolves a checksum-pinned runtime at **build** time, not
  when a player starts a game. Verify embedded frameworks, install names,
  signatures and load paths in actual archives, including the Mac dynamic
  runtime. Retain app sandboxing. Keep the same product identity and private
  storage for the eventual upgrade; use isolated test data in the prototype.
- Confirm file export on Mac. Today's sandbox and [validation script](../Scripts/validate.sh)
  require user-selected **read-only** files. For a native Save panel, plan
  [user-selected read/write](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox)
  on Mac only, with the corresponding validation and privacy review. No broad
  file-system access. Do not change entitlements for the prototype's core tests.

## Integration boundaries

Use the existing app and framework. Names below describe responsibilities,
not new packages or a general-purpose engine framework.

| Owner | Responsibilities | Must not own |
| --- | --- | --- |
| App shell | Keep Start Practice first. Add a secondary Play & Record entry; route setup, resume and focused play. | Chess rules, inference or an extra copy of the line. |
| CNF core: game session | Validate commands, maintain the timeline, result and settings, derive legal next actions, produce PGN. | SwiftUI, engine binaries, audio, practice grading or timers. |
| CNF core: local game store | Serialize and validate versioned snapshots, replace atomically, recover locally. | The Fluency Profile, imported-game files or iCloud coordination. |
| App: play coordinator | Accept one command at a time; publish saved state, manage view selection, requests, lifecycle and speech. | Reimplementing rules or writing practice statistics. |
| App: engine adapters and asset provider | Only Maia can return a proposed move. Stockfish returns a score or failure. Asset provider supplies verified local file access. | Mutating the game, navigating, grading or touching the Library. |

Add a focused journey alongside training in [AppFoundationView](../ChessNotationFluencyApp/AppFoundationView.swift).
Keep [FluencyAppModel](../ChessNotationFluencyApp/FluencyAppModel.swift)
responsible for routing and the existing profile gate, not a second game
engine. Preserve delayed profile refresh on returning to browsing. Do not add
engine work to profile preparation or change [TrainingSessionEngine](../ChessNotationFluencyCore/TrainingSessionEngine.swift).

Reuse [SANInputState](../ChessNotationFluencyCore/SANInputState.swift) with
its keypad tokens and physical keyboard handling. The current
[fixed keypad](../ChessNotationFluencyApp/FixedSANResponseKeypad.swift) calls
practice-specific actions. Give the shared controls explicit edit and submit
callbacks, labels and accessibility hints. **Play Move** and **Record Move**
must not call **Check Answer**. Keep the old grading and focus behavior intact.

Use ChessUI's vertical `ChessMoveListView` and selected-ply scrolling. Show
whose turn it is and a large latest Maia reply beside the entry field, with
no acknowledgement tap. **Verify Position** temporarily opens a read-only
`ChessBoardView` oriented to the player with the last move highlighted.
Record mode can also accept board attempts, including a promotion choice.
Keep the same state through rotation, Duo folding, window resizing and
keyboard changes. Never create a second writer or engine for another scene.

## One game, one line

The authoritative game is the standard starting position, a linear sequence
of legal moves, and an explicit game ending when needed. A **ply** is one
player's move. Use [GameTimeline](https://github.com/Trickfest/SwiftChessTools/blob/v1.5.0/Sources/ChessCore/GameTimeline.swift)
for the accepted line and display records. Reconstruct a ChessCore `Game`
at a ply for legality, repetition and status. Keep that non-Sendable game
inside the rules operation; pass immutable values across tasks. No parallel
history of board images, SAN strings, engine recommendations or variations.

### Accepting a move

1. Confirm the session is live, the expected side owns the turn and there
   is no result or outstanding write. Review mode cannot submit moves.
2. Resolve input against the **pre-move** position. For text, obtain canonical
   SAN for legal candidates with [SANSerializer](https://github.com/Trickfest/SwiftChessTools/blob/v1.5.0/Sources/ChessCore/SANSerializer.swift).
   Its parser alone is insufficient: it strips check/mate suffixes and accepts
   castling zeros. Compare the submitted token with the canonical spelling.
   **Strict** requires equality. **Relaxed** also permits removing one final
   `+` or `#` from the canonical spelling only. Require one match. Reject
   wrong or extra suffixes, wrong case, omitted captures, ambiguous origins,
   missing promotions and `0-0`. Keep invalid text editable; do not advance.
3. For board input or a Maia reply, resolve the actual move including promotion
   and check it against the same legal set. Never trust a view's legality flag
   or an engine response as authorization. Append to a candidate timeline.
4. Determine the ending, then atomically save the candidate. Only on success
   publish the new line, clear committed input, announce the move and start
   eligible new work. A failed write cannot leave the player one move ahead
   of the recoverable game.

The timeline verifies legality, **not** permission to keep playing after an
automatic draw. Check [Game.status](https://github.com/Trickfest/SwiftChessTools/blob/v1.5.0/Sources/ChessCore/Game.swift)
before and after each ply, including recovery. Honor mate, stalemate, material
and dead-position detection, fivefold repetition and the 75-move rule. Offer
only currently available threefold/50-move claims and validate with `claimDraw`.
Proposal: Maia takes an available claim on its turn before inference. In the
recorder, never claim for the humans. Store resignation, agreement, claimed
draw or human-entered result separately from the line. Reject a result that
contradicts a forced ending. Abandoning a draft is not resigning.

### Review and correction

| Action | Effect |
| --- | --- |
| Inspect a move / Verify Position | A separate cursor selects the position to display without changing the live line. Suppress new requests while reviewing. Return to Live restores the same input and turn. |
| Take Back vs. Maia | Cancel pending work. Remove the last human move and any subsequent Maia reply together. If playing Black, keep Maia's opening move. Disable before the first human move. |
| Undo / Redo in Record | Remove or restore one ply, including its resulting status. Preserve redo across relaunch. Confirm before a different move discards the forward line. |
| Correct from an earlier ply | Preview the affected continuation. Confirm replacement before truncating. In Maia play choose a position on the human's turn. Validate the replacement before saving; clear superseded results. |
| Finish / rematch | Stop engine work. Keep the final line available for inspection, export and explicit Library save. A rematch starts a distinct game, not another branch in the old one. |

Entering history while Maia is pending invalidates the pending request. On
return, request a reply only if one is still owed. A move already being saved
finishes before a queued correction. A physical-board mismatch alone requires
no edit. Correcting a recorded ending is explicit; never mutate a previously
exported PGN or saved Library copy.

For example, after `1. e4 e5` the player moves a knight to f3 on the
physical board but types the legal `Nc3`. Take Back returns to `1…e5` whether
Maia is thinking or has already replied. Entering `Nf3` creates a new
revision. Even though the move count matches, the old response cannot
appear, be spoken or supply the new score.

## Engine and speech lifecycle

Run one play coordinator on the main actor. Keep model loading, inference,
search, file I/O and blocking shutdown off it. Each effect carries a game ID,
saved revision, position ply, and a request ID unique to its service. Check
all of them, the active mode and the turn after every suspension and again
at acceptance. A repeated position or identical move number is not identity.

- On position change, invalidate old requests and clear the score immediately.
  On pause, correction, backgrounding, abandonment or exit, also stop speech
  and cancel searches. Discard late output even if cancellation was too late.
  Invalidate only evaluation when switching it off; don't cancel Maia.
- While inactive, issue no new gameplay work. Finish an in-flight save, then
  release expensive resources on background/exit. Await teardown before
  replacement. Resume from committed state without replaying old speech.
  On memory pressure release evaluation first; if necessary unload Maia
  and offer retry from the saved line. Never downgrade the opponent.
- Record mode creates no engine or speech services. Entering practice or a
  recorder does not depend on the availability of either engine.

### Maia-3: moves only

Use one lazily prepared [MaiaSession](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Docs/Architecture.md)
per active game, reused across turns. Send the standard root FEN and complete
accepted coordinate history, not a snapshot of the latest board. Set
`useHistory` explicitly to true. Let the model handle side normalization and
its eight-position history window. If the human chose Black, request White's
opening move immediately after the initial save.

Expose a single modeled Lichess rating (600–2600), not a guaranteed Elo.
For the prototype, use that value for both model inputs to simulate peers.
Apply rating changes on the player's turn to the next prediction, without
reloading the model. Sample the legal distribution with `MaiaSampler`
(default temperature 1, TopP 1); no best-move override, Stockfish filter or
artificial thinking timer. Use controlled responses in rule tests.

Recheck legality and persist exactly one reply. If preparation or prediction
fails, or no legal reply is returned in an ongoing position, preserve the
game and offer Retry or Take Back. The native operation may finish after
cancellation: drain it before unloading. Never start two model loads at once.

### Stockfish: optional score only

Use one [SFEngine](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.0/README.md)
per process at most. It redirects process-wide C++ streams; direct Maia
does not. Keep the NNUE file available unchanged through shutdown. Use
`ChessUCI` commands from validated moves only, never raw user text.

- **Off** (default): no asset request or engine. **On Demand**: evaluate the
  live position once on request. **Live**: request a bounded score after
  each committed move, coalescing rapid changes. Prioritize Maia; skip an
  obsolete search rather than delay a reply. No continuous background search.
- Wait for `uciok`, configure one thread, a small hash and one line, then wait
  for `readyok`. Send the root plus full move list. Begin with 250 ms per search
  as a prototype budget, not a player clock. Keep ordered callbacks serialized.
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
and [Stockfish provenance](https://github.com/Trickfest/StockfishEmbedded/blob/v1.17.0/Docs/Provenance.md).
Total: **454,394,772 bytes** uncompressed. This excludes the app and runtime
and is not the App Store transfer size or the peak memory footprint.

| First use | File | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| Play Against Maia | `maia3-79m.onnx` | 316,034,244 | `3454b03ae78baa64a87b345fdb1a457265d912caec531039b074f07eda0d8010` |
| Enable evaluation | `nn-6abd563d6cfa.nnue` | 138,360,528 | `6abd563d6cfaffd0d648c21bfd0417a90984907ea824c45cf21da6d211a708df` |

**Both files are ordinary signed app resources**, not asset packs. Build
from the two sibling paths documented in the [prototype guide](PlayAndRecord.md).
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

Propose **one local game slot**, including a finished game until the player
chooses what to do with it. Offer Resume or View Result from Play & Record.
Before New Game, Rematch or Abandon would replace it, offer a way back and
confirm any loss. Never overwrite silently. A device-local save is not a
second iCloud profile.

| Durable snapshot in private Application Support | Reconstructed or transient |
| --- | --- |
| Schema version, game ID, increasing revision, mode, creation date, stable PGN tags | Display rows, selected historical ply, board orientation derived from preferences |
| Standard root, validated coordinate moves with promotion, recorder redo line, result and reason, state (active, paused, finished) | Current position, repetition counts, legal moves, SAN and side to move derived by replay |
| Resolved human color, rating, input mode, evaluation and speech choices, compatible engine/model IDs | Loaded engines, resource paths, task IDs, transient input, audio and evaluation output |

- Use one serialized writer outside both profile and imported-game storage.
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
- Do not synchronize snapshots, include them in Reset Statistics, increment
  practice counts. Ordinary device
  backup is distinct from app-managed synchronization. Keep all processing
  local. Review [privacy disclosures](Privacy.md) before release.

### From game to PGN

Use [PGNSerializer](https://github.com/Trickfest/SwiftChessTools/blob/v1.5.0/Sources/ChessCore/PGNSerializer.swift)
with the accepted line, consistent result and stable standard tags. Default
to neutral human labels unless supplied; do not infer names from an account.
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

## Step 4: private feasibility prototype

Use [PlayAndRecord.xcodeproj](../PlayAndRecord.xcodeproj) and its shared
scheme. It compiles the same CNF core sources without the catalog resources,
adds isolated game logic and adapters, and owns its own sandbox and local
save. See [setup, checks and device handoff](PlayAndRecord.md).
The production Xcode project, entitlements, practice behavior and private
Library are untouched. The prototype shares PGN text and verifies the real
importer in temporary storage; it does not save to a user's Library.

### Build and test in this order

1. **Package and load check.** Inspect resolution, compile for native arm64
   Mac, iPhone and iPad, and inspect linked runtime slices. Start each engine
   independently, then together. Exercise missing and corrupt files. Do this
   before building out the screens.
2. **Rules and recovery.** With fake delayed replies, play either side,
   record both colors, undo/redo and correct the line. Test Strict vs.
   Relaxed, check/mate, disambiguation, promotion, castling, en passant,
   resignation and draws. Try double submit, late replies, save failures
   and relaunch before and after a reply. Round-trip a completed PGN through
   the existing importer in isolated storage.
3. **Real gameplay.** Play from the initial position to a result against
   local Maia-3. Change strength, repeat a spoken reply, verify the position
   and try all three score settings. Check a Black-to-move score, mate and
   interrupted searches. Use legality, correct side and one saved response
   as assertions, not a particular random move. Confirm no searches or
   model loads in a recorder-only run.
4. **Device measurements.** Compare the idle recorder, Maia alone and Maia
   with Live evaluation using the same replayable positions. Measure cold
   load to first reply, warm median/p95, save latency, peak memory, retained
   memory after repeated exits, energy and thermal behavior. Include repeated
   background/foreground transitions and a sustained game. On the test phone,
   start with 10 enter/exit cycles and a 15-minute session per configuration,
   recording at least 30 warm replies in each Maia run. Use Instruments on
   hardware; simulator timing is not battery or memory evidence.

[Maia's standalone measurements](https://github.com/Trickfest/MaiaEmbedded/blob/v2.2.0/Docs/Benchmarks.md)
show roughly 755 MiB peak on the tested mobile devices. That is **not** a
combined-app budget. Start with one session and bounded Stockfish work;
test the least capable available phone before committing to Live evaluation.
If memory pressure, energy or input latency is unacceptable, first serialize
work and reduce evaluation cost. Report remaining limits before changing the
feature set. Do not substitute an older Maia model.

### Review before production work

- **Engineering:** demonstrate offline play after installation, correct
  round-trips, no duplicate/stale effects or lost committed moves, no engine
  work at startup, no crashes or continuing memory growth. Report measurements,
  device coverage, untested OS versions and failures separately. Do not treat
  isolated package measurements as a pass.
- **Owner:** try a real board as White and Black. Can you follow the last
  reply at a glance, recover from a wrong entry and resume without guessing
  whose turn it is? Record a few moves using both input methods. Check speech
  and VoiceOver separately. No hardware is needed for architecture review.
- **Only after accepting the prototype:** confirm production Home and game
  layouts, migrate the proven game core and adapters, verify the signed bundle,
  Library handoff and native file export. Verify offline relaunch, upgrades,
  accessibility, playback and practice regressions on all three platforms.
  Reconcile notices, actual licenses and [distribution checks](EngineLicensing.md#before-distributing-an-engine-linked-build)
  before TestFlight. Follow the [release validation guide](Validation.md);
  the full catalog audit and outstanding two-device iCloud checks are release
  work, not part of this prototype.
