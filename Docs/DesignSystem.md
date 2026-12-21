# Chess Notation Fluency Design System

This document records the visual language and adaptive behavior that ordinary
product flows must preserve.

## Design Fixture Boundary

Everything in the design-state catalog remains available as an explicit
fixture-driven surface. Those fixtures deliberately use in-memory sample data
and deterministic transitions so every important screen and state can be
inspected independently from the product engine. Ordinary launches now use the
catalog-backed training path, the 5,000-game Library, and the personal PGN
import flow without purchase gates.

The fixture catalog does **not** by itself prove:

- PGN loading, validation, catalog selection, or import
- real-game move sequencing or opponent-move timing
- canonical SAN generation, grading, correction, or distractor generation
- progress calculations, statistics, or session persistence
- profile creation, document opening, iCloud access, file coordination, or sync
- physical-device behavior of external-keyboard connection and key handling
- App Store distribution or installed release behavior

The ordinary product paths are implemented outside the fixture catalog;
fixture transitions remain visual evidence only. The keyboard monitor and pure visibility policy
are implemented, but real iPhone/iPad attach/detach, typing, deletion, and
Return behavior still require physical hardware. Debug builds use the
paintbrush badge and explicit fixture disclosures to distinguish design states
from working product behavior; non-Debug builds omit those internal controls.

## Product Character

Chess Notation Fluency is a serious, calm learning tool for short practice
sessions. It should feel like a first-party Apple app rather than a game portal,
web dashboard, or collection of mini-games.

The design follows these principles:

1. Make one useful action obvious, especially the remembered `Start Practice`
   action.
2. Keep the board and current notation task visually dominant during practice.
3. Use progressive disclosure for configuration, metadata, storage, and future
   features.
4. Prefer native navigation, controls, menus, sheets, typography, and system
   behaviors over ornamental custom UI.
5. Use restrained surfaces and whitespace; do not turn every value into a card.
6. Communicate correctness, warnings, and errors with symbols and words as well
   as color.
7. Make a one-minute session feel complete rather than abbreviated.

## Visual Foundations

### Typography

- System type styles are the default; there are no fixed-size body fonts.
- Page titles use `largeTitle` with bold weight.
- Optional uppercase eyebrows use semibold caption text and restrained tracking.
- Page explanations use body text with the semantic secondary foreground style.
- Section labels and primary actions use headline weight.
- SAN answers, move-strip cells, and state counters use monospaced system text.
- Metrics use a semibold `title2` value and a secondary caption label.
- Text that can wrap uses a vertically flexible layout rather than truncation.

### Spacing And Shape

The shared fixture constants are:

| Token | Value | Purpose |
| --- | ---: | --- |
| Page padding | 22 pt | Standard content inset |
| Section spacing | 22 pt | Separation between major content groups |
| Content width | 760 pt | Readable maximum width for browsing pages |
| Compact radius | 18 pt | Sections and compact grouped surfaces |
| Large radius | 26 pt | Focused exercise surfaces |

Sections currently use 18-point internal padding. These values are a coherent
starting system, not a ban on context-specific native spacing.

### Color And Surfaces

- The app uses the system-adaptive SwiftUI teal color as its accent.
- Primary, secondary, tertiary, separator, background, and bar roles use
  semantic system styles.
- Light and Dark Mode must carry the same hierarchy and legibility.
- Selected rows, active move-strip cells, and feedback backgrounds use restrained
  tinting plus a symbol, label, border, or selection trait.
- Rounded secondary-background sections separate related content without heavy
  shadows or decorative glass.
- Thin material is limited to the temporary fixture badge. Under the actual
  Reduce Transparency setting, the badge uses an opaque secondary background.
- Prominent and secondary actions use adaptive high-contrast fills and explicit
  foreground roles. Disabled, selected, correct, incorrect, and revealed states
  retain a text, symbol, border, value, or selection trait, so color is never
  the only carrier of meaning.

### Symbols, Board, And Chess Language

- SF Symbols identify standard actions and destinations.
- Decorative symbols are hidden from accessibility when adjacent text already
  communicates their meaning.
- Section titles expose heading traits. Compound metrics and choices expose one
  concise label/value pair rather than reading decorative subviews separately.
- The training fixture uses the shared `ChessUI` board rather than recreating a
  board in the app.
- The board remains square and keeps the selected player at the bottom.
- SAN, castling, capture, promotion, check, and mate examples use canonical
  notation in the UI copy.
- Board-to-SAN and SAN-to-Board remain distinct in both the preserved fixtures
  and the working catalog-backed training path.
- Mixed is a third mode alongside both focused modes.
  Mixed alternates the existing Read & Play and Watch & Write presentations in
  the same fixed training geometry; it must not introduce a layout jump when
  the task direction changes.

### Actions And Feedback

- Each task screen has one visually dominant bordered-prominent action.
- A bordered action is secondary; a plain action is tertiary.
- Destructive or safe-exit choices never compete visually with Resume or Retry.
- `Start Practice` has dominant one-action placement on Home and empty
  Progress. Its adjacent summary exposes the remembered
  mode, perspective, answer method, phase when applicable, and round count or
  Full Game.
- Routine success is deliberately terse: one green checkmark with `Correct`,
  followed by a short perceptible hold and automatic advancement. It does not
  repeat the SAN, instruct experienced learners to continue, or require another
  tap. VoiceOver receives a longer hold and an explicit `Correct` announcement.
- Reduce Motion suppresses app-authored movement transitions while preserving
  state changes, text, symbols, and the timing needed to understand feedback.
- Incorrect SAN keeps the answer editable and shows one compact `Incorrect`
  treatment with only the most useful targeted diagnostic. It never advances
  the exercise; once corrected, the answer uses the same brief `Correct` cue
  and automatic handoff as a first-try answer.
- Wrong legal and illegal board moves use one concise corrective treatment and
  keep the exercise on the same source position.
- At standard text sizes, multiple-choice SAN answers use a compact two-column
  grid with at least 44-point touch targets inside the fixed response deck. All
  four normal choices remain available without vertically scrolling the
  training stage. At accessibility text sizes the choices stack in a deliberate
  answer presentation when the main stage cannot contain them comfortably.
- A compact recovery row uses consistent icon-only Replay and Reveal controls
  while preserving the explicit VoiceOver actions `Replay Move`, `Show Answer`,
  and `Show Move` plus pointer help. Reveal's trailing slot becomes the tinted
  answer-detail control after use, so neither recovery control jumps when the
  answer is shown. The row remains secondary to the current primary task. Its
  visible bordered surfaces are deliberately shallow while their touch targets
  remain at least 44 points;
  accessibility layouts move it into the deliberate answer presentation rather
  than compressing it or growing the standard stage.
- `Replay Move` appears only where Watch & Write has an observed learner move
  to replay. It restores the pre-move board long enough for a captured piece to
  reappear, then presents the same source move without changing the move strip,
  prior attempts, or partially entered SAN.
- `Show Answer` resolves Watch & Write with the canonical SAN; `Show Move`
  resolves Read & Play by applying and presenting the canonical source move.
  Both use a neutral tinted answer treatment and an ordinary Continue action,
  never the green `Correct` treatment.
- Revealed exercises retain prior wrong attempts but receive no correct or
  first-try credit. Session summaries always identify them separately as
  `Revealed`, including a zero value when none were revealed.
- Correct, incorrect, wrong legal move, and illegal move remain distinguishable
  through symbols and text without relying on red, green, or orange alone.
- The standard SAN keypad uses a stable five-row response deck rather than an adaptive
  stream of equal-width buttons. Castling shortcuts are wide enough to remain
  legible; promotion, editing, and the integrated Check or Continue action stay
  single-line and at least 44 points high on touch platforms.
- The fixed keypad scales its visible glyphs through the largest standard text
  size. The single-line SAN readout and move strip scale farther, within their
  allotted height. These limits apply only to the fixed controls: surrounding
  text still follows the system size, and the controls keep their full
  accessibility labels and hit areas.
- The response deck has square outer corners, matching the board's geometry and
  avoiding edge-control clipping. In a stacked composition it shares the
  board's exact width whenever the complete stage fits. A height-constrained
  ordinary iPhone may center a slightly narrower board over the minimum-width deck
  to preserve the fixed keypad on one screen; a side-by-side composition may
  keep a narrower response column when matching the board would create unused
  space.
- Automatic source and opponent presentations preserve their short pacing hold
  with one centered activity indicator. Transient status prose is omitted from
  the visible UI but remains available as the indicator's accessibility label.
- Touch-only typed practice on iPhone and iPad always uses the app SAN keypad;
  Apple's general-purpose software keyboard is not part of focused training.
  When a physical keyboard is present, a software-keyboard-suppressed entry
  surface feeds the same visible SAN buffer and acquires input focus when the
  training view first appears. A manual keypad override preserves the partial
  answer without preventing attached-hardware input. Mac retains its native
  editable keyboard-first surface.
- An attached-keyboard idle hint is limited to `Type SAN`; the adjacent primary
  action and standard Return behavior need no repeated instruction.

### Fixed Training Stage

Focused practice is a fixed stage, not a scrolling form. At standard training
sizes:

- the board, current task, answer or move controls, and essential recovery
  actions remain available without vertical scrolling
- the board and response-deck frames remain stable across awaiting-answer,
  incorrect, replay, reveal, correct, opponent-playback, and next-prompt states
- one redaction-safe horizontal move strip replaces the tall scoresheet; it is
  attached directly below the board at exactly the board's width and follows
  the active move while keeping the hidden learner SAN out of visible and
  accessibility output
- compact feedback reuses an existing response-deck slot instead of inserting
  another row that would move surrounding content
- touch-only iPhone and iPad typed practice reserves the same five-row app
  keypad deck throughout the exercise, with submission integrated into it

The resolver uses the actual available pane dimensions and accessibility text
requirement, never a device-name test. It may choose a stacked stage, a
side-by-side stage, a short-wide stage, or a deliberate answer presentation.
The last option is an intentional accessibility and extreme-geometry behavior,
not permission to return to an internally scrolling or dynamically shrinking
main stage.

Before using the separate Answer page at ordinary text sizes, a height-limited
pane may use four keypad rows, or a narrow pane six columns and five rows.
These variants retain at least 44-point keys, move castling/promotion to a
native `Special` menu, and keep Delete, Clear (an explicitly labeled accessible
icon), and Check available. The familiar keypad remains unchanged wherever it
fits. The response variant is fixed across Mixed direction and feedback changes;
only geometry/text changes may select another composition.

On iOS 27.1+, the fixed stage consumes active division reserved regions with
their system clearance margins. The square board and attached move strip stay
together in one region, with the response deck in the other. Book/tabletop
placement follows local rectangle geometry rather than device or orientation
names. A truly constrained folded pane uses the existing dedicated Answer
fallback within a usable region. With no active division, this logic is inert.
Native toolbars, tab bars, sheets, and their safe areas remain system-managed.

At accessibility Dynamic Type sizes, nonessential toolbar prose may collapse
to a concise combined accessibility value and recovery labels may remain
icon-only visually while retaining full labels and hints. Browsing forms may
scroll normally; the active training task never hides an essential action
behind vertical scrolling.

### Copy

Copy is concise, direct, and encouraging without becoming whimsical. It should:

- name the mental task: Watch & Write or Read & Play
- use “canonical SAN” when exact notation is being assessed
- explain why a control is disabled or a profile is unavailable
- acknowledge that even a very short practice session counts
- label sample values and nonfunctional controls as design fixtures

## Adaptive Platform Rules

The platforms share state and visual language but do not force one identical
layout everywhere.

| Context | Browsing shell | Focused practice | Supporting presentation |
| --- | --- | --- | --- |
| Compact iPhone | Four native tabs, each with its own navigation stack; toolbar Settings | Fixed stacked board and response deck; an extreme short pane may use the dedicated answer presentation | Game Info pushes from Library; contextual information and Settings use sheets |
| Large or landscape iPhone | Compact shell remains; the current pane may enable a side-by-side or short-wide practice composition | Board stays square and does not resize as the exercise changes state | Native adaptive sheets; no fixed desktop-width panel |
| Regular iPad | Stable-width sidebar/detail split with visually separated Settings | Fixed side-by-side stage when the detail pane permits; stacked or dedicated-answer adaptation in narrower panes | Wide Library panes open the game list at its supported maximum width beside Game Info; narrower Library panes push the selected game to Game Info even when the enclosing iPad retains a regular sidebar |
| iPad multitasking | Available pane geometry, not device identity, determines the shell and training composition | Narrow scenes use fixed stacked or dedicated-answer presentation; wider scenes preserve board dominance side by side | Sheets and popovers retain native adaptation |
| Mac | Single resizable main window with a bounded navigation sidebar and separated Settings destination | Fixed side-by-side stage in ordinary windows, with actual-pane adaptation as the window narrows | Native menus and shortcuts route Settings into the main detail area; Library keeps a persistent resizable game-list/detail split that cannot auto-collapse during ordinary resizing |

Browsing pages scroll and cap their readable content width. Metric collections
fall back from a horizontal row to a vertical stack when accessibility text
requires it. Practice configuration replaces segmented controls with menu-style
controls at accessibility Dynamic Type sizes. Its two direction choices share
one row whenever the current iOS pane can comfortably contain both, whether
that pane belongs to an iPhone or iPad; narrower panes, accessibility text
sizes, and Mac keep the ordered vertical stack. The iOS Practice page also
selects comfortable or compact spacing from its available height before using
scrolling as the final fallback. Supporting sheets avoid fixed iOS minimum
sizes and allow content to scroll.

The Mac main window currently opens at 1180 by 780 points and has a 760 by 520
point minimum. Focused practice does not make a vertically constrained response
panel scroll or resize the board; the actual-pane resolver changes the complete
composition instead.

## Accessibility And User Preference Intent

### Dynamic Type

- All explanatory and action copy uses system text styles.
- The review presets are System, XXXL, and Accessibility 3.
- Headers may wrap; primary actions and recovery choices must remain reachable.
- Horizontal metrics, session rows, and picker groups must adopt vertical or
  menu-based alternatives before they become cramped.
- The board remains square and must not resize merely because the answer or
  feedback state changed. When enlarged text cannot coexist comfortably with
  the board and response deck, use the deliberate answer presentation instead
  of clipping, internal scrolling, or shrinking touch targets.

### VoiceOver And Nonvisual Meaning

- Page titles and important state titles expose heading traits.
- Selected configuration choices expose the selected trait.
- The move strip and feedback groups provide combined, meaningful descriptions.
- The move strip announces the active learner cell as hidden until it is
  supplied or revealed and never exposes future SAN through accessibility.
- Every SAN fragment that is legitimately visible to the learner is marked for
  character-by-character VoiceOver speech with punctuation. This applies to
  Read & Play prompts, played move-strip cells, multiple-choice answers, the
  SAN answer buffer, and revealed feedback; `Ra5` must be heard as `R A 5`, not
  as a word.
- When a new Read & Play move becomes actionable, VoiceOver focus moves to the
  visible `Move the piece to …` instruction. Recovery actions remain available
  afterward but must not become the default focus ahead of the learning task.
- Shortcut keys need spoken meanings such as “Castle kingside,” not just a
  literal reading of punctuation.
- Watch & Write automatic playback and Replay Move announce the physical piece
  change—piece, source, destination, capture, castling, en passant, and
  promotion as applicable—without speaking the hidden canonical SAN. The
  resulting read-only board retains its orientation summary and exposes all
  square contents for deliberate square-by-square exploration.
- Information conveyed by tint also has text, shape, selection, or symbol cues.

### Contrast And Transparency

- Validate the actual system Increase Contrast setting in Light and Dark Mode.
- Teal text, keypad labels, dividers, disabled controls, and selected cells are
  specific contrast review targets.
- Reduce Transparency replaces nonessential material with an opaque semantic
  surface. Content hierarchy may not depend on translucency.

### Motion And Haptics

- Reduce Motion must remove nonessential travel and use immediate changes or a
  restrained crossfade.
- A move presentation must retain a persistent non-motion cue so reducing motion
  does not remove the information being tested.
- Replay still presents the restored pre-move position before changing to the
  source-game result when Reduce Motion removes piece travel.
- Loading, opponent-move, correction, and completion fixtures must not require
  animation to be understood.
- Haptics are not implemented in this design milestone. Later integration should
  reserve subtle feedback for meaningful success, warning, or error events and
  avoid feedback on routine navigation.

### Keyboard, Focus, And Pointer

- Native controls preserve platform focus rings and Full Keyboard Access.
- The typed-answer fixture establishes the placement of the shared SAN buffer.
  Ordinary touch-only iPhone and iPad practice uses the app keypad; ordinary
  hardware-keyboard practice and Mac expose the focusable entry path.
- Mac menus expose Start Practice, practice configuration, pause/resume, Game
  Info, Replay Move with Command-R, answer/move reveal, keypad visibility, and
  destination navigation.
- Plain custom rows must still show understandable pressed, selected, hover, and
  keyboard-focus behavior during hands-on review.

## Play & Record

Keep Home practice-first. Use a secondary entry for the scoresheet. In play,
prioritize the last reply, side to move and editable SAN. Position review is
deliberate and visually separate. In Record, users can switch to board entry.
Place Flip Board next to the turn in recording and in the toolbar in review.
At accessibility text sizes, move the recorder’s Flip Board button below the
turn and give Resume Game or View Result the full width without decorative icons.
Show a saved game's status and last move before presenting setup. Give
Resume Game or View Result the primary emphasis, keep New Game visible,
and separate destructive actions from both. Only a confirmed replacement
or removal can discard a saved game.
The scoresheet header pairs a quiet, single-line opening name with a fixed
ECO code. Keep the complete variation available in Verify Position and to
VoiceOver. Never announce the opening over a spoken reply.
Stack the move list above input in narrow or tall panes and use columns when
space permits. Keep the input controls reachable with large type. Never use
the practice grading colors to imply the quality of a move. The four Debug
fixtures below are static previews, not storage or engine tests.

In Record a Game, show “Tap a move to review or edit” in the first three
recordings with moves. A move tap dismisses it for that game. Keep the
opening, White and Black headers and principal actions stationary while
rows scroll. From 20 numbered rows show the visible range and Go to Move.
Use a five-column number picker with fewer columns for large type. Jumping
highlights the row and leaves the choice of player to the user.
Reserve space for the widest range label so scrolling cannot resize the
list. Keep the chosen row visible across rotation and text-size changes,
including when room for only one row remains.

Review starts after the selected move. Correct shows its pre-move position
and player until a legal entry replaces that label with Preview and the
resulting board. Use one candidate across notation and board. Keep full-size
keys on compact phones, reducing the optional notation board first. At
accessibility sizes, let the explanation, secondary choices and scoresheet
scroll while Fix or Save stays in reach. Use columns when the pane has room.

Use a pencil for changed moves, a warning symbol and text for the first
problem, and a clock for waiting moves. Show an insertion target in the
missing player’s column. Keep Delete under More. After a single saved
correction, show the last row and offer View to return to the edit. Give
each move a spoken number, side, SAN and annotation or waiting state.

## Exact Design Scenario Catalog

`DesignScenario` is the single ordered catalog used by the debug browser,
launch arguments, and automation. Raw identifiers are stable review contracts.
Replay and reveal are catalog-backed integration behaviors; they do not replace
or silently reclassify any of the 39 preserved fixture scenarios below.

### Launch & Storage

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `welcome` | Welcome | First launch after the app creates its one private profile |
| `profile-resolving` | Resolving Profile | Automatic private-profile and iCloud availability check |
| `profile-unavailable-icloud` | Profile Unavailable | Retry state that never creates a replacement history |
| `settings-icloud-storage` | Settings — iCloud Storage | Utility hierarchy with automatic private iCloud placement |
| `settings-local-storage` | Settings — Local Storage | Utility hierarchy with private device-local placement |

### Browsing

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `home` | Home | One-action re-entry with remembered practice choices |
| `practice-board-to-san` | Configure Board to SAN | Complete Board-to-SAN configuration placement |
| `practice-san-to-board` | Configure SAN to Board | Configuration with answer method omitted |
| `practice-unavailable` | Practice Disabled | Disabled practice plus recovery explanation |
| `progress-empty` | Progress — Empty | First-use explanation and dominant Start Practice |
| `progress-populated` | Progress — Populated | Metrics and recent sample sessions |
| `library-populated` | Game Library | Library scopes, representative games, and permanent Import PGN affordance |
| `game-info-library` | Game Info — Library | Metadata reached from Library push or list/detail selection |
| `game-info-contextual` | Game Info — Contextual | Metadata over focused practice without losing the session |
| `import-pgn` | Import PGN — Ready | Ready for pasted text or a selected PGN file |
| `import-pgn-success` | Import PGN — Imported | Multi-game success plus a skipped duplicate |
| `import-pgn-duplicate` | Import PGN — Duplicate | Content-identical game skipped without creating another copy |
| `import-pgn-failure` | Import PGN — Validation Error | Contextual validation failure that saves no game |

### Training Presentations

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `training-b2san-typed-white-opening` | Watch & Write — Keyboard | Keypad-hidden typed entry, White, opening |
| `training-b2san-keypad-white-middlegame` | Watch & Write — Keypad | App-owned SAN keypad, White, middlegame |
| `training-b2san-keypad-black-middlegame` | Watch & Write — Black | App-owned SAN keypad with Black at the bottom |
| `training-b2san-choice-white-endgame` | Watch & Write — Choices | Four plausible-looking fixture answers, White, endgame |
| `training-san2board-white-opening` | Read & Play — White | SAN prompt and interactive board placement, White, opening |
| `training-san2board-black-endgame` | Read & Play — Black | SAN prompt and Black-at-bottom board, endgame |
| `training-preceding-opponent-orientation` | Preceding Move Orientation | Opponent move establishes the later starting position |
| `training-opponent-move-playing` | Opponent Move Presentation | Noninteractive opponent reply presentation |

### Feedback & Completion

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `training-answer-correct` | Correct Answer | Success treatment with non-color meaning |
| `training-answer-incorrect` | Incorrect Answer | Selected incorrect choice with retry path |
| `training-targeted-correction` | Targeted Correction | Specific canonical-SAN coaching without advancing |
| `training-board-move-wrong` | Wrong Legal Move | Legal move that differs from the source-game fixture |
| `training-board-move-illegal` | Illegal Move | Illegal attempt distinct from a wrong legal move |
| `training-exercise-complete` | Exercise Complete | Brief completion bridge before the next task |
| `training-paused` | Practice Paused | Resume or safely end the short session |
| `summary-complete` | Session Summary | Completed-session fixture result |
| `summary-ended-early` | Early-Exit Summary | Completed fixture work retained after safe exit |

### Play & Record

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `game-setup` | Play & Record — Setup | Choose Otter or record both sides |
| `game-otter` | Play Against Otter | Prominent reply and SAN input, no board |
| `game-recorder` | Record a Game | Two-player local scoresheet |
| `game-result` | Game Result | Outcome, export and Library copy |

There are 39 scenarios. The tables above mirror the browser's visual grouping.
Previous and Next use this exact declaration order:

```text
welcome
profile-resolving
profile-unavailable-icloud
home
practice-board-to-san
practice-san-to-board
practice-unavailable
progress-empty
progress-populated
library-populated
game-info-library
game-info-contextual
import-pgn
import-pgn-success
import-pgn-duplicate
import-pgn-failure
settings-icloud-storage
settings-local-storage
training-b2san-typed-white-opening
training-b2san-keypad-white-middlegame
training-b2san-keypad-black-middlegame
training-b2san-choice-white-endgame
training-san2board-white-opening
training-san2board-black-endgame
training-preceding-opponent-orientation
training-opponent-move-playing
training-answer-correct
training-answer-incorrect
training-targeted-correction
training-board-move-wrong
training-board-move-illegal
training-exercise-complete
training-paused
summary-complete
summary-ended-early
game-setup
game-otter
game-recorder
game-result
```

Additions or raw-identifier changes must update this document, the design-review
matrix, relevant UI tests, and launch examples in the same change.

## Debug Review Controls

The design browser, paintbrush fixture badge, and design launch arguments are
available only in Debug builds. In the app, activate the badge from a browsing,
launch/profile, or summary screen. On Mac, use **Design > State Browser…** or
Shift-Command-D. The browser supports search, Previous/Next traversal, all 39
scenarios, and appearance controls.

Use a direct launch for repeatable review:

```text
-designState <raw-identifier>
-designColorScheme system|light|dark
-designDynamicType xxxlarge|xxxl|accessibility3
-designContrastIncreased
-designReduceTransparency
-designReduceMotion
```

Color scheme and Dynamic Type directly override the SwiftUI preview environment.
The three accessibility toggles also record fixture review intent in custom
environment values. They are not substitutes for enabling the real operating
system settings, and a toggle is meaningful only where the target component
consumes that value. Final sign-off must use the real Increase Contrast, Reduce
Transparency, and Reduce Motion settings as well.

Legacy compatibility shortcuts remain available:

| Argument | Scenario |
| --- | --- |
| `-prototypeOnboarding` | `welcome` |
| `-prototypePractice` | `practice-board-to-san` |
| `-prototypeTraining` | `training-b2san-keypad-white-middlegame` |
| `-prototypeSummary` | `summary-complete` |

Debug UI-automation launches expose the current raw identifier through the
invisible `design-state-id` element. Ordinary Xcode launches and Release builds
omit all such state markers so VoiceOver encounters only product content. See
[Validation.md](Validation.md#physical-device-and-accessibility-review) for
physical-device and accessibility regression review.
