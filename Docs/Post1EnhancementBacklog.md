# Chess Notation Fluency Post-1.0 Enhancement Backlog

Date: September 20, 2026

Last updated: October 31, 2026

Status: Items 9 and 11–13 are implemented and owner-approved, included in the
approved 1.2.0 (5) update. Other items remain proposed; this document does
not establish a release order or public availability.

## Version 1.0 Boundary

The version 1.0 scope is the baseline, not a reason to expand a release
candidate implicitly. New work requires explicit approval, focused tests, and
applicable owner review. This backlog does not establish live App Store status.

Enhancements should preserve the product's current character:

- a serious notation-learning tool rather than an arcade game
- native iPhone, iPad, and Mac experiences
- private, offline-first use without an app account or advertising
- no chess engine unless a later, separately approved feature truly requires one
- app-specific training and storage behavior in Chess Notation Fluency, with
  reusable chess rules, notation, and board behavior in SwiftChessTools

## 1. Voice as a First-Class SAN Answer Method

Status: Deferred after physical-device prototype review on October 3, 2026.

The user found both Apple on-device recognizers too unreliable on iPhone for
the intended natural, low-friction chess input and chose to stop after the
speech-only prototype. Do not implement the spoken-chess parser or practice
integration without renewed approval and new evidence of improved recognition.
Chess-specific vocabulary is not assumed to fix missing words or changed
squares; the app must not guess the intended answer to repair recognition.

The full Debug-only experiment, refined input design, API research, checklist,
tests, and review outcome are saved on `branch/voice-integration` at commit
`51b6847`. Preserve that branch both locally and on GitHub; the prototype code
is not merged into `main`. The proposal below is historical reference, not an
active implementation plan.

Priority: Deferred.

### Goal

Add `Voice` beside the existing typed/keypad and multiple-choice answer methods.
Voice should be a native input path, not a thin wrapper around keyboard
dictation and not a third-party speech service.

Practice configuration, completed-exercise records, and statistics should
identify Voice as its own answer method even though it ultimately submits
canonical SAN through the same grading engine as typed input.

The learner should be able to speak either notation or natural chess language.
Representative accepted phrases include:

- `R C6` or `rook C6`
- `rook takes C6` or `rook captures C6`
- `knight F3`, `knight takes F7 check`, or `pawn to D4`
- `king-side castle` or `short castle`
- `queen-side castle` or `long castle`
- natural promotion, check, mate, and source-disambiguation phrases

The vocabulary and grammar must be deliberately flexible about capitalization,
spacing, filler words such as `to`, spoken file names, and common variants such
as `takes` and `captures`.

### Recommended interaction

Use push-to-talk rather than an always-listening microphone. The response area
should show an unmistakable listening state, a live or final transcript, and
the canonical SAN interpretation.

By default, a recognized phrase should populate the same answer field used by
typed input and wait for the learner to press `Check Answer`. It should not
submit automatically. This gives the learner a chance to verify recognition and
prevents a speech error from being counted as a notation mistake. A later
preference could permit automatic submission only for high-confidence,
unambiguous interpretations, but it should be opt-in.

If speech identifies exactly one legal move, the app should generate and show
that move's canonical SAN. For example, `rook C6` may become `Rc6` or `Rxc6`
according to the actual board position. This is intentionally a natural-speech
mode: it tests recognition of the move and reinforces the correct notation by
showing the canonical result before grading.

If more than one legal move matches, the app must not guess or record an
attempt. It should ask for clarification using the smallest useful distinction,
such as which rook or source file, and may also present the legal candidates.
An unrecognized or illegal phrase likewise remains an input problem, not a
scored chess error.

### Parsing approach

Do not grade the raw transcript as a string. Parse it into a small spoken-move
intent containing, as applicable:

- piece or pawn
- destination square
- optional source file, rank, or square
- capture wording
- promotion piece
- castling side
- optional check or mate wording

Resolve that intent against the legal moves in the current position. Use
SwiftChessTools to generate canonical SAN for each matching legal move, then
feed the selected canonical SAN through the existing answer and grading path.
This makes legality and the board position authoritative instead of an
ever-growing list of transcript substitutions.

Microphone capture, permission handling, listening UI, answer confirmation,
and training statistics belong in Chess Notation Fluency. A UI-independent
spoken-chess parser and legal-move resolver should live in SwiftChessTools if a
prototype demonstrates that it is reusable by the recorder or other chess apps.

### Apple-only, on-device speech boundary

Use Apple's Speech and AVFoundation frameworks only. The implementation should
evaluate the current `SpeechAnalyzer` stack with both `SpeechTranscriber` and
`DictationTranscriber` on the shipping iOS, iPadOS, and macOS SDKs before making
the final API choice:

- `SpeechTranscriber` exposes Apple's newer general-purpose on-device model.
- `DictationTranscriber` supports on-device dictation models plus contextual
  strings and custom vocabulary, which may be valuable for short chess phrases.
- `AnalysisContext` can bias recognition toward piece names, files, castling,
  captures, promotion, check, and mate.
- Apple manages the speech-model assets in system storage; the app should not
  bundle or manage a third-party model.

There must be no server fallback. If the required on-device model or locale is
unavailable, Voice should explain that clearly and leave typed/keypad and
multiple-choice entry fully usable. If a compatibility implementation uses
`SFSpeechRecognizer`, it may run only when on-device recognition is supported
and required.

Request microphone access only when the learner first invokes Voice. Do not
save raw audio, upload audio or transcripts, or retain the transcript beyond
what is necessary to confirm and record the submitted answer. Revisit the
privacy policy and App Store privacy answers when the feature is implemented,
even if all processing remains local and no data is collected.

### Acceptance direction

- Voice works on supported iPhone, iPad, and Mac hardware without a network.
- Spoken SAN and the approved natural-language variants resolve to the correct
  canonical SAN across quiet moves, captures, checks, mates, castling,
  promotion, and disambiguation.
- Ambiguous, unavailable, interrupted, and low-confidence recognition never
  creates a scored attempt without confirmation.
- VoiceOver announces listening, transcript, interpretation, ambiguity, and
  permission/error states without competing with speech capture.
- The existing input methods remain unchanged and available.

## 2. Casual Game Recorder

Priority: High, but a distinct product surface rather than an extension of the
practice loop

### Goal

Provide an electronic scoresheet for casual over-the-board games. The learner
can record each move by moving a piece on the board, typing SAN with the
existing keypad or physical keyboard, or using the proposed Voice input. All
three paths should append the same legal move and canonical SAN to one game.

This is explicitly a recorder, not an analysis engine. The app should say so in
the interface and help text. It should also explain that electronic-device use
may be prohibited in tournaments and that the feature is intended for casual
games where the other player permits it.

### Recommended first release

1. Start from the standard initial position.
2. Optionally enter White, Black, event/location, and date metadata.
3. Choose board orientation and begin with White to move.
4. Enter each move through board, SAN keypad/keyboard, or Voice.
5. Validate legality, generate canonical SAN, update the board, and append the
   move to a visible scoresheet.
6. Autosave the draft after every accepted move so an interruption does not
   lose the game.
7. Allow repeated Undo and Redo. Editing an earlier move should require
   confirmation before discarding the later branch.
8. Finish with `1-0`, `0-1`, draw, or unfinished as the result.
9. Save the finished game into the private personal-game library, synchronize
   it through the existing private iCloud/local-storage policy, and allow PGN
   export through the system share sheet.

Illegal board moves, invalid SAN, recognition failures, and voice ambiguities
must not advance the position. Selecting another friendly piece should retain
the existing reselection behavior and should not create a move or error.

The first recorder release should omit clocks, engine evaluation, opening
advice, and arbitrary-position setup. Those features would substantially widen
the scope and are unnecessary for replacing a paper scoresheet in a casual
game. Starting-position import and clock support can be considered later if
real use demonstrates a need.

### Architecture boundary

SwiftChessTools already owns legal move application, canonical SAN, PGN
serialization, board interaction, and move-list presentation; reusable
recorder primitives should remain there. Chess Notation Fluency should own the
recorder route, draft lifecycle, metadata form, private persistence, iCloud
synchronization, and integration with its personal Library and Practice flows.

Voice is deferred and is not a prerequisite for the recorder. A future recorder
can start with board and typed/keypad input. If Voice is later revived, share
its parser between training and recording rather than building an independent
speech implementation.

### Product-placement decision still needed

The recorder needs quick access during a real game, but it should not crowd the
version 1 training navigation. Before implementation, prototype two options:

- a prominent `Record Game` action in Library plus a secondary Home action
- a dedicated top-level `Record` destination if hands-on use shows it is frequent

Choose the smallest presentation that remains immediately discoverable.

## Additional Candidates

These are recommendations, not approved commitments.

### 3. Explain This SAN

After an answer, offer a concise breakdown such as `Raxd1+` = rook, the rook
from the a-file, captures on d1, giving check. This would teach why the canonical
answer has each symbol without introducing engine analysis.

### 4. Practice Mistake Patterns

Turn the existing Progress mistake-pattern summaries into a short targeted
practice action. Generate sessions emphasizing the learner's actual weak
features—captures, checks, mates, castling, promotion, or disambiguation—while
retaining real-game positions and the current side-specific flow. Keep the
selection explainable and avoid opaque difficulty scores.

### 5. Saved Practice Presets

Let learners save a few named combinations of direction, perspective, answer
method, phase, and length. Home could expose the most recently used preset
without adding another setup step to normal practice.

### 6. Personal-Game Organization and Export

As imported and recorded collections grow, add favorites, lightweight tags or
collections, metadata editing, multi-select deletion, and export of one or more
personal games as PGN. This should operate only on personal games; the bundled
catalog remains curated and read-only.

### 7. App Shortcuts for Practice

Expose native App Intents for starting the current configuration or a saved
preset. This could support Shortcuts, Siri, Spotlight, and widgets without an
account or remote service. It should follow saved presets rather than creating
a second configuration system.

### 8. Timed Fluency Challenges and Personal Bests

Add an optional challenge mode built around short time limits such as 30, 60,
or 120 seconds. The learner's primary goal is to complete as many correct
exercises as possible before time expires. Record personal bests without adding
public leaderboards, virtual currency, lives, or other arcade framing.

A score is meaningful only when compared with the same challenge category.
At minimum, the personal-best key should include:

- time limit
- direction: Board to SAN, SAN to Board, or Mixed
- answer method: typed/keypad, multiple choice, or the proposed Voice method
- perspective: White or Black
- starting phase: opening, middlegame, endgame, or any

Do not compare a 60-second opening multiple-choice result with a 60-second
middlegame typed result. Positions later in a game are generally more complex,
and the different input methods have materially different interaction costs.
If future testing shows that some of the categories are statistically
equivalent, they can be combined later; the initial data model should retain
the distinctions.

Use first-try correct exercises as the primary score. Accuracy, total attempts,
and average response time can provide context and deterministic tie-breaking.
Revealed answers do not score. An incorrect answer remains part of the session
statistics but should not produce a negative point system.

For fairness, count down only while the learner is able to respond. Pause the
challenge clock during automatic move presentation, transition animation,
system permission prompts, voice ambiguity clarification, and the app's Pause
screen. This keeps the record dependent on notation fluency rather than device
performance or fixed interface delays. The timer should stop cleanly at zero
without turning a partially entered answer into a mistake.

Store challenge results and personal bests in the private Fluency Profile so
they synchronize through the existing iCloud/local-storage policy. Progress
should show the current score, prior best for the exact category, and a concise
history. Keep this mode optional and separate from ordinary untimed practice so
the existing calm learning experience remains the default.

### 9. Physical Keyboard Input While the App Keypad Is Visible

Status: Implemented locally on `main` and approved after physical Mac, iPad, and
iPhone review October 3, 2026. Included in the approved 1.2.0 (5) update.
The native answer
field now remains active with the app keypad shown. Its supported hardware
alphabet is derived from the existing keypad tokens, including `O`, `-`, and
`=` for castling and promotion.
Unsupported insertion is ignored; native deletion, selection, and Return
submission remain available. Keyboard-only entry stays unrestricted and exact
grading is unchanged. No new preference, global key listener, or dependency
change is required.

On iPad with an attached keyboard and on Mac, keep accepting physical-keyboard
input even when the app's chess keypad is the selected input surface. A learner
should be able to type an answer such as `Bf3` without first switching to the
system-keyboard presentation.

Route physical keystrokes through the same answer buffer and validation rules
as taps on the app keypad. Accept only characters or commands represented by
the current chess keypad—piece letters, files, ranks, capture, check, mate,
castling, promotion, delete, clear, and submit as applicable—and ignore other
typing without creating an attempt or changing focus. Preserve the existing
touch keypad, accessibility labels, and explicit system-keyboard mode.

This is a convenience enhancement for hardware-keyboard users, not a version
1.0 defect and not a reason to change the intentionally keypad-only compact
iPhone presentation.

### 10. User-Requested iCloud Refresh and Sync Status

Consider an explicit `Check iCloud Now` operation for occasions when Progress,
imported games, or other profile-backed state has not yet appeared on a second
device. On iPhone and iPad this could use the standard pull-to-refresh gesture;
Mac could expose a toolbar or menu command with the same meaning.

The interface and documentation must be honest about the two independent legs
of document synchronization:

1. The device that made the change must upload its newer file to iCloud.
2. The receiving device must discover and download that newer cloud version.

A receiving device cannot retrieve data that the source device has not yet
uploaded. Consequently, this action must not claim to force all devices into
sync or guarantee immediate results.

The preferred initial experiment is a narrow manual refresh rather than a
storage redesign. It should:

- show a visible `Checking iCloud…` state
- ask `FileManager` to synchronize the existing ubiquitous profile and
  imported-game files with `startDownloadingUbiquitousItem(at:)`
- observe the relevant downloading status and errors
- perform coordinated reads after the requested downloads settle
- adopt a retrieved profile only through the existing newer-file and safe-
  session rules
- report a truthful result such as `Updated from iCloud`, `Up to date`, or a
  specific connectivity/download error

Apple documents that `startDownloadingUbiquitousItem(at:)` starts a missing
download and, when a local copy already exists, synchronizes it with the cloud
version. This may reduce the receiving-device portion of the delay, but it does
not force another device to upload or make iCloud propagation deterministic.

A later experiment could use a live `NSMetadataQuery` while relevant screens
are visible so the UI reacts promptly to iCloud metadata changes. That would
improve observation rather than accelerate the service and carries more
lifecycle complexity. Replacing the current private document design with
record-oriented CloudKit synchronization would be a much larger architectural
decision and is not justified unless post-launch use reveals a stronger need.

This enhancement is optional post-1.0 polish. The validated version 1 behavior
remains automatic eventual synchronization, and variable delays of seconds or
occasionally minutes are acceptable for its expected usage.

### 11. Explicit Cancel for Reset Statistics on iPhone and iPad

Implementation: Complete and owner-approved; included in the approved 1.2.0 (5) update.

Add an explicit `Cancel` action to the Reset Statistics confirmation on iPhone
and iPad. The current presentation is safe—tapping outside the dialog dismisses
it without deleting anything—but that implicit escape is less discoverable
than the explicit Cancel button already shown on Mac.

This is minor post-1.0 polish rather than a version 1.0 defect. The destructive
reset must continue to require deliberate confirmation, and cancellation must
never modify saved statistics. The mobile presentation should preserve the
system destructive styling, add a clearly labeled Cancel action with the
appropriate accessibility role, and remain dismissible through standard
platform gestures and attached-keyboard escape behavior.

### 12. App Appearance Preference

Implementation: Complete and owner-approved; included in the approved 1.2.0 (5) update.
The intermittent Settings-sheet appearance refresh issue was accepted as
non-blocking; dismissing the sheet restores the correct appearance.

Add an Appearance setting with three explicit choices:

- `System` — continue following the device's current Light/Dark appearance
- `Light` — keep Chess Notation Fluency in Light Mode regardless of the system
- `Dark` — keep Chess Notation Fluency in Dark Mode regardless of the system

`System` should remain the default so existing behavior and platform
expectations do not change. Apply an explicit override to the entire app,
including practice, Settings, sheets, dialogs, and supporting screens, and
verify that system-provided surfaces remain legible in each mode.

Treat this as a per-device preference rather than part of the synchronized
Fluency Profile. A learner may reasonably want Dark Mode on a Mac while leaving
an iPhone or iPad set to System. Persist the selection locally across launches,
expose clear selected-state and VoiceOver information, and retain the existing
Light/Dark accessibility and contrast validation when implemented.

### 13. Board Coordinate Display Preference

Implementation: Complete and owner-approved; included in the approved 1.2.0 (5) update.

Add a Board Coordinates setting with three explicit choices:

- `Hidden` — do not draw rank or file labels
- `Inside` — draw labels inside the edge squares, preserving the version
  1 appearance
- `Outside` — draw rank labels to the left of the board and file labels
  below it; this is the default for devices without a saved choice

Apply the preference consistently to every app-owned chessboard used in live
practice and supporting product screens. Changing it should update a visible
board immediately without restarting a session or the app. Treat it as a
per-device visual preference so, for example, an iPhone can retain inside
labels while a larger iPad or Mac uses outside labels.

SwiftChessTools now provides the required reusable board behavior through
`ChessBoardModel.showsCoordinateLabels` and
`ChessBoardModel.coordinateLabelPlacement`, including the `inside` and
`outside` placements. Chess Notation Fluency should own only the Settings UI,
local persistence, and propagation of the selected preference to its board
models.

Outside labels preserve the board view's existing outer frame by using a label
gutter and slightly reducing the playable board area. Validate the result on a
compact iPhone as well as representative iPad and Mac layouts. Hiding visual
labels must not remove square coordinates from VoiceOver descriptions or other
accessibility behavior.

## Deferred Publication and Giving Decisions

Keep the application repository private unless the user explicitly chooses
publication timing and a license. A possible model is paid App Store convenience
with public source available for self-builds, without artificial restrictions
designed to frustrate them. Publication requires content/dependency-license,
private-configuration, privacy, and secret review. It is not implied by an
App Store release.

Separately decide whether to adopt charitable giving, including Lichess or another chess-oriented nonprofit as a possible recipient,
calculation basis, percentage, treatment of fees/taxes, payment cadence, and
reporting language. This is an idea, not a public commitment or release blocker.

## Suggested Sequence

The first three Voice steps below are suspended as of October 3, 2026 and
remain only as the original reference plan. Other enhancements do not need to
wait for Voice; their implementation still requires separate user approval.

1. Run a small physical-device speech prototype against Apple's current SDK and
   compare the available on-device transcribers with chess vocabulary.
2. Build and unit-test the spoken-intent parser independently from microphone UI.
3. Implement Voice input with explicit confirmation and cross-platform hands-on
   review.
4. Add any personal-library metadata/export foundation required by recording.
5. Implement the casual recorder using board and typed/keypad input with
   existing SwiftChessTools legality, SAN, PGN, board, and move-list capabilities;
   optional Voice support remains deferred.
6. Prototype timed challenges after establishing fair clock semantics and the
   exact personal-best category key.
7. Choose among the additional candidates using post-launch feedback rather
   than expanding all of them at once.

## Apple References for the Future Speech Spike

- [Speech framework](https://developer.apple.com/documentation/speech/)
- [SpeechAnalyzer](https://developer.apple.com/documentation/speech/speechanalyzer)
- [SpeechTranscriber](https://developer.apple.com/documentation/speech/speechtranscriber)
- [DictationTranscriber](https://developer.apple.com/documentation/speech/dictationtranscriber)
- [AnalysisContext contextual strings](https://developer.apple.com/documentation/speech/analysiscontext/contextualstrings)
- [On-device recognition support](https://developer.apple.com/documentation/speech/sfspeechrecognizer/supportsondevicerecognition)
- [Requiring on-device recognition](https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition)
