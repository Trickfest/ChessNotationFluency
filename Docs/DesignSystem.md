# Chess Notation Fluency Design System

Status: Approved Phase 3 Steps 5 and 6 design baseline as of August 13, 2026.
This document records the visual language and adaptive behavior that ordinary
product flows must preserve.

## Prototype Boundary

Everything in the design-state catalog remains available as an explicit
fixture-driven surface. Those fixtures deliberately use in-memory sample data
and deterministic transitions so every important screen and state can be
inspected independently from the product engine. Ordinary launches now use the
catalog-backed Steps 8–15 training path.

The fixture catalog does **not** by itself prove:

- PGN loading, validation, catalog selection, or import
- real-game move sequencing or opponent-move timing
- canonical SAN generation, grading, correction, or distractor generation
- progress calculations, statistics, or session persistence
- profile creation, document opening, iCloud access, file coordination, or sync
- physical-device behavior of keyboard connection detection and input switching
- purchases, content unlocking, or App Store behavior

The first three items above are implemented and tested in the ordinary Step 15
learning path except for PGN import; the fixture transitions remain visual
evidence only. The keyboard monitor and pure visibility policy are implemented,
but real iPad attach/detach behavior awaits physical hardware. Progress
calculations and all persistence, storage, purchase, and unlock behavior remain
later work. The paintbrush badge and explicit fixture disclosures distinguish
design states from working product behavior.

## Product Character

Chess Notation Fluency is a serious, calm learning tool for short practice
sessions. It should feel like a first-party Apple app rather than a game portal,
web dashboard, or collection of mini-games.

The design follows these principles:

1. Make one useful action obvious, especially Quick Practice.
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
- SAN answers, scoresheet cells, and state counters use monospaced system text.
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
- Selected rows, active scoresheet cells, and feedback backgrounds use restrained
  tinting plus a symbol, label, border, or selection trait.
- Rounded secondary-background sections separate related content without heavy
  shadows or decorative glass.
- Thin material is limited to the temporary fixture badge. Under the actual
  Reduce Transparency setting, the badge uses an opaque secondary background.

### Symbols, Board, And Chess Language

- SF Symbols identify standard actions and destinations.
- Decorative symbols are hidden from accessibility when adjacent text already
  communicates their meaning.
- The training fixture uses the shared `ChessUI` board rather than recreating a
  board in the app.
- The board remains square and keeps the selected player at the bottom.
- SAN, castling, capture, promotion, check, and mate examples use canonical
  notation in the UI copy.
- Board-to-SAN and SAN-to-Board remain distinct in both the preserved fixtures
  and the working catalog-backed training path.

### Actions And Feedback

- Each task screen has one visually dominant bordered-prominent action.
- A bordered action is secondary; a plain action is tertiary.
- Destructive or safe-exit choices never compete visually with Resume or Retry.
- Quick Practice remains the dominant re-entry action on Home and empty Progress.
- Routine success is deliberately terse: one green checkmark with `Correct`,
  followed by a short perceptible hold and automatic advancement. It does not
  repeat the SAN, instruct experienced learners to continue, or require another
  tap. VoiceOver receives a longer hold and an explicit `Correct` announcement.
- Incorrect SAN keeps the answer editable and shows one compact `Incorrect`
  treatment with only the most useful targeted diagnostic. It never advances
  the exercise; once corrected, the answer uses the same brief `Correct` cue
  and automatic handoff as a first-try answer.
- Wrong legal and illegal board moves use one concise corrective treatment and
  keep the exercise on the same source position.
- At standard text sizes, multiple-choice SAN answers use a compact two-column
  grid with at least 44-point touch targets. Each new prompt scrolls that grid
  into view once so all four normal choices are immediately available on a
  narrow phone without repeatedly moving the panel during feedback. At
  accessibility text sizes the choices stack and remain reachable by scrolling.
- A compact recovery row keeps `Replay Move`, `Show Answer`, and `Show Move`
  secondary to the current primary task. Its visible bordered surfaces are
  deliberately shallow while their touch targets remain at least 44 points;
  the row stacks rather than compresses at accessibility Dynamic Type sizes.
- `Replay Move` appears only where Watch & Write has an observed learner move
  to replay. It restores the pre-move board long enough for a captured piece to
  reappear, then presents the same source move without changing the scoresheet,
  prior attempts, or partially entered SAN.
- `Show Answer` resolves Watch & Write with the canonical SAN; `Show Move`
  resolves Read & Play by applying and presenting the canonical source move.
  Both use a neutral tinted answer treatment and an ordinary Continue action,
  never the green `Correct` treatment.
- Revealed exercises retain prior wrong attempts but receive no correct or
  first-try credit. Session summaries identify them separately as `Shown`.
- Correct, incorrect, wrong legal move, and illegal move remain distinguishable
  through symbols and text without relying on red, green, or orange alone.
- The SAN keypad uses stable semantic rows rather than an adaptive stream of
  equal-width buttons. Castling shortcuts occupy a dedicated, wider row;
  promotion and editing controls remain single-line and at least 44 points high
  on touch platforms.
- Selecting the app SAN keypad on iPhone or iPad is an input-mode change: the
  editable field resigns focus so Apple's software keyboard is dismissed, the
  partial SAN remains in the shared buffer, and a non-text focus target keeps
  physical-keyboard entry available without summoning the software keyboard.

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
| Compact iPhone | Four native tabs, each with its own navigation stack; toolbar Settings | Board above the prompt and answer region; tab bar removed | Game Info pushes from Library; contextual information and Settings use sheets |
| Large or landscape iPhone | Compact shell remains; available width may enable a side-by-side practice composition | Board stays square and essential answer controls remain reachable | Native adaptive sheets; no fixed desktop-width panel |
| Regular iPad | Sidebar/detail split with visually separated Settings | Side-by-side board and exercise panel when width permits | Library uses list/detail; narrow multitasking collapses to the compact shell |
| iPad multitasking | Size class and available geometry, not device identity, determine the shell | Narrow scenes use compact composition; wider scenes preserve board dominance | Sheets and popovers retain native adaptation |
| Mac | Single resizable main window with sidebar; native Settings scene | Side-by-side board and exercise panel in the same window | Native menus, keyboard shortcuts, list/detail Library, and resizable panes |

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
point minimum. A vertically constrained regular practice layout may scroll its
exercise panel while the board remains outside that scroll region.

## Accessibility And User Preference Intent

### Dynamic Type

- All explanatory and action copy uses system text styles.
- The review presets are System, XXXL, and Accessibility 3.
- Headers may wrap; primary actions and recovery choices must remain reachable.
- Horizontal metrics, session rows, and picker groups must adopt vertical or
  menu-based alternatives before they become cramped.
- The board may become smaller, but it must remain square and must not force the
  prompt or essential answer action offscreen without a reachable alternative.

### VoiceOver And Nonvisual Meaning

- Page titles and important state titles expose heading traits.
- Selected configuration choices expose the selected trait.
- Scoresheet and feedback groups provide combined, meaningful descriptions.
- Shortcut keys need spoken meanings such as “Castle kingside,” not just a
  literal reading of punctuation.
- Read-only board fixtures need a useful orientation/state description. The
  eventual accessible training behavior remains a product requirement; a test
  identifier alone is not sufficient evidence.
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
- The typed-answer fixture establishes the placement of a focusable SAN entry;
  it does not implement physical-keyboard detection.
- Mac menus expose Quick Practice, practice configuration, pause/resume, Game
  Info, Replay Move with Command-R, answer/move reveal, keypad visibility, and
  destination navigation.
- Plain custom rows must still show understandable pressed, selected, hover, and
  keyboard-focus behavior during hands-on review.

## Exact Design Scenario Catalog

`DesignScenario` is the single ordered catalog used by the debug browser,
launch arguments, and automation. Raw identifiers are stable review contracts.
Replay and reveal are catalog-backed integration behaviors; they do not replace
or silently reclassify any of the 35 preserved fixture scenarios below.

### Launch & Profiles

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `welcome` | Welcome | First launch before a profile is selected |
| `profile-choice` | Open or Create Profile | Existing-profile and local/iCloud placement choices |
| `profile-resolving` | Resolving Profile | Blocking state while the selected document appears to open |
| `profile-unavailable-icloud` | Profile Unavailable | Recovery from a selected profile that cannot be opened |
| `settings-icloud-profile` | Settings — iCloud Profile | Utility hierarchy with a shared profile location |
| `settings-local-profile` | Settings — Local Profile | Utility hierarchy with a device-local profile |
| `profile-management-icloud` | Profile Management — iCloud | Shared-profile management placement |
| `profile-management-local` | Profile Management — Local | Move-to-iCloud placement and local-history warning |

### Browsing

| Raw identifier | Browser title | Fixture intent |
| --- | --- | --- |
| `home` | Home | One-action re-entry with remembered practice choices |
| `practice-board-to-san` | Configure Board to SAN | Complete Board-to-SAN configuration placement |
| `practice-san-to-board` | Configure SAN to Board | Configuration with answer method omitted |
| `practice-unavailable` | Practice Disabled | Disabled practice plus recovery explanation |
| `progress-empty` | Progress — Empty | First-use explanation and dominant Quick Practice |
| `progress-populated` | Progress — Populated | Metrics and recent sample sessions |
| `library-populated` | Game Library | Four coverage fixtures and permanent Import PGN affordance |
| `game-info-library` | Game Info — Library | Metadata reached from Library push or list/detail selection |
| `game-info-contextual` | Game Info — Contextual | Metadata over focused practice without losing the session |
| `import-pgn` | Import PGN Explanation | Permanent future-feature explanation |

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

There are 35 scenarios. The tables above mirror the browser's visual grouping.
Previous and Next use this exact declaration order:

```text
welcome
profile-choice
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
settings-icloud-profile
settings-local-profile
profile-management-icloud
profile-management-local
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
```

Additions or raw-identifier changes must update this document, the design-review
matrix, relevant UI tests, and launch examples in the same change.

## Debug Review Controls

The design browser and design launch arguments are available only in Debug
builds. In the app, activate the paintbrush fixture badge from a browsing,
launch/profile, or summary screen. On Mac, use **Design > State Browser…** or
Shift-Command-D. The browser supports search, Previous/Next traversal, all 35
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

The invisible accessibility element `design-state-id` exposes the current raw
identifier to UI automation. See [DesignReview.md](DesignReview.md) for the
required review procedure and sign-off matrix.
