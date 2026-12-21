# Chess Notation Fluency Information Architecture

This document defines primary surfaces, navigation, and adaptation across
iPhone, iPad, and Mac. It is the product architecture contract; visual styling
and the Debug fixture catalog are described in [DesignSystem.md](DesignSystem.md).

Ordinary launches use live catalog-backed practice, both training directions,
Mixed mode, remembered configuration, private durable statistics, and personal
PGN import. All 5,000 bundled games and personal import are available by default
without a purchase. Unfinished practice sessions are not restored after process
termination. Play & Record is separate: it keeps one resumable scoresheet
on this device, including completed games until replaced or abandoned.

The single app-managed profile uses private iCloud storage when available and
a private local fallback. Saves occur after completed exercises and sessions;
whole-file iCloud conflict handling does not introduce custom record merging.
Imported games have separate private storage. Debug design fixtures remain
available for visual regression, not proof of these live behaviors.

## Architectural Principles

1. **Start Practice is the dominant path.** Once the app has prepared the
   Fluency Profile, Home reaches the first exercise with one action and no setup
   interstitial.
2. **Configuration is available without becoming a tollbooth.** Practice is a
   peer browsing destination for deliberately changing session settings; it is
   not inserted into Start Practice.
3. **Training is a focused mode, not another tab.** Starting a session replaces
   the browsing shell so the board, prompt, and answer controls receive the
   available canvas. Pause is the safe way out.
4. **Secondary material stays discoverable but quiet.** Progress, Library,
   Game Info, and Settings do not compete with the active
   exercise.
5. **One app-managed profile gates the product shell.** There is no user-facing
   profile file or local/iCloud choice. The app opens the same hidden profile
   automatically, prefers its private iCloud container, and uses private local
   storage only when iCloud is disabled or signed out. Temporary uncertainty
   never causes a second history to be created silently.
6. **The product model is shared; the navigation chrome is not forced to be
   identical.** Compact iPhone navigation, an adaptive iPad sidebar, and native
   Mac windows and menus express the same hierarchy in platform-appropriate
   ways.

These decisions follow Apple's current guidance to use tab bars for peer
top-level destinations, sidebars when the canvas can sustain them, concise
menus for commands, and clearly organized Settings:

- [Tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars)
- [Sidebars](https://developer.apple.com/design/human-interface-guidelines/sidebars)
- [Menus](https://developer.apple.com/design/human-interface-guidelines/menus)
- [Settings](https://developer.apple.com/design/human-interface-guidelines/settings)
- [Designing for macOS](https://developer.apple.com/design/human-interface-guidelines/designing-for-macos/)

## Route Model

The application has three structural layers:

1. **Profile resolution** decides whether the product can open.
2. **The browsing shell** contains the four peer destinations Home, Practice,
   Progress, and Library, plus platform-appropriate access to Settings.
3. **Focused journeys** replace browsing with either Training followed by
   Session Summary, or Play & Record with its saved game, setup,
   scoresheet, position review and result. They never share scoring or progress.

Game Info, Pause, PGN Import, and compact-platform Settings are
contextual presentations over one of those layers. They do not become
top-level destinations.

```mermaid
flowchart TD
    Launch["Launch"] --> Resolve["Resolve active Fluency Profile"]
    Resolve -->|"First launch; profile prepared"| Welcome["Welcome"]
    Welcome --> Home["Home"]
    Resolve -->|"Usable profile"| Home
    Resolve -->|"Active profile unavailable"| Unavailable["Active Profile Unavailable"]
    Unavailable -->|"Retry succeeds"| Home

    Home -->|"One-action Start Practice"| Training["Training"]
    Home -->|"Play & Record"| Slot{"Game on this device?"}
    Slot -->|"No"| Setup["New game setup"]
    Slot -->|"Yes"| Saved["Saved game actions"]
    Saved -->|"New Game or confirmed removal"| Setup
    Setup -->|"Cancel with a saved game"| Saved
    Setup -->|"Start; confirm any replacement"| Score["Otter or two-player recording"]
    Saved -->|"Resume Game or View Result"| Score
    Score -->|"Pause or Done"| Saved
    Saved -->|"Save & Exit or Home"| Home
    Setup -->|"Home"| Home
    Home -->|"Customize"| Practice["Practice Configuration"]
    Practice -->|"Start Practice"| Training
    Training --> Pause["Paused"]
    Pause -->|"Resume"| Training
    Pause -->|"End Practice safely"| Summary["Session Summary"]
    Training -->|"Session complete"| Summary
    Summary -->|"Done"| Home
    Summary -->|"Practice Again"| Training
    Summary -->|"View Progress"| Progress["Progress"]

    Home -. "Browsing shell" .-> Practice
    Practice -. "Browsing shell" .-> Progress
    Progress -. "Browsing shell" .-> Library["Game Library"]
    Library --> GameInfo["Game Info"]
    Library --> Import["Import PGN"]
    Home --> Settings["Settings"]
    Training --> GameInfo
    Summary --> GameInfo
```

## Launch And Profile Resolution

### First launch

First launch has no account creation, tutorial, profile naming, storage picker,
or document browser. The app first prepares its one hidden profile, using the
private iCloud container when available or private on-device storage when
iCloud is disabled. **Welcome** then explains the two-way notation practice and
offers `Start Practicing` as its only primary action.

### Returning launch

Normal launches briefly resolve the previously active profile and open Home
directly. They do not show onboarding, a document picker, or practice
configuration. The last valid practice choices appear beneath the Start
Practice action so the learner knows what one tap will start.

A downloaded iCloud representation remains active during normal offline use or
temporary availability uncertainty. If iCloud later becomes definitively
disabled or signed out, the app carries the validated active/downloaded profile
into private Application Support storage and reconciles it with any preexisting
local profile. A newer reset wins for copies of the same profile; otherwise
the app uses the history timestamp and deterministic UUID tie breaker. When
iCloud becomes available again, the winning local history is validated and
promoted automatically.

On launch and each transition back to the active scene, the app asks iCloud for
the latest remote representation before performing a coordinated profile
reload only when the learner is in the browsing shell. An active practice
session and its summary retain their in-memory profile state; returning to them
does not introduce a remote profile underneath an unfinished or just-completed
session. Saving applies the intended change to the latest available file. If
a save encounters a reset that supersedes the current session, the app ends
practice with a clear explanation and offers to start a new session. The app
does not continuously observe the document because local
exercise saves would otherwise be mistaken for incoming changes. Explicit
fetch failures are nonfatal: the downloaded representation stays active and the
system continues its automatic synchronization. The app does not expose
upload diagnostics or a manual sync control.

### Temporarily unavailable active profile

An unavailable active profile is a blocking recovery surface, not a toast over
an empty Home screen. It appears when iCloud is enabled but the app cannot yet
confirm either the private cloud profile or a legitimate existing local
fallback. The recovery surface contains:

- `Retry` as the primary action
- a plain explanation that no replacement local profile was created

The system document infrastructure owns iCloud synchronization. A missing
network connection alone does not trigger this surface when the downloaded
iCloud representation or a legitimate local fallback is usable. The app never
interprets a temporary resolution failure as permission to create a replacement
local profile.
Loading and profile-resolution failures use this same structural location, with
location- and state-specific fixture copy.

## Browsing Shell

The browsing shell has four peer destinations:

| Destination | Purpose | Primary action |
| --- | --- | --- |
| Home | Fast reentry, remembered-session summary, and recent context | `Start Practice` |
| Practice | Full session configuration | `Start Practice` |
| Progress | Overview and session history, including the empty state | Contextual; `Start Practice` when empty |
| Library | Browse the included games and open their metadata | Select a game for `Game Info` |

`Start Practice` is an action on Home, not a fifth navigation destination.
`Settings` is secondary utility navigation and therefore is not a fifth iPhone
tab. The active profile and its storage location appear in Settings rather than
occupying permanent space on every content screen.

### Home

Permanent placement:

- page title and compact active-profile status at the top
- a single visually dominant `Start Practice` action
- one line summarizing the remembered mode, perspective, Board-to-SAN answer
  method, phase when applicable, and round count or Full Game; a new profile
  begins with Mixed, White, Type, Any, and 3 rounds
- `Customize Practice` immediately below; it selects the Practice destination
  rather than presenting a duplicate configuration screen
- `Play & Record`, a secondary entry, also available from the Mac menu
- a restrained recent-practice/progress preview below the primary actions
- Settings access in the compact-platform toolbar

Start Practice starts a fresh Training session immediately when remembered settings and the
active profile and its storage are ready. While storage finishes preparing, Home
labels the disabled action `Preparing Practice…` and enables it when ready.
Profile recovery, not a configuration sheet, handles
invalid prerequisites. Each valid choice made in Practice immediately updates
and persists the remembered Home setup; Start Practice starts that setup but is
not a Save button. `Practice Again` reuses the same setup and chooses a
different eligible game when possible.

### Full practice configuration

Practice is a stable top-level destination. It groups the independent choices
in this order:

1. mode: `Mixed`, `Board to SAN`, or `SAN to Board`
2. perspective: `White` or `Black`
3. answer method for Board to SAN: `Type` or `Multiple Choice`
4. phase: `Any`, `Opening`, `Middlegame`, or `Endgame`
5. session length: 3, 5, or 10 full-move rounds, or `Full Game`

The ordinary Home and Practice source remains `Random Included Game` by default.
A Game Info route can temporarily fix that source to the selected game for
one session, but game identity is never stored in the remembered Home preset.
Answer method is hidden when SAN to Board is selected because it does not apply.
Phase is disabled or omitted for Full Game because a complete game always
starts at the initial position. `Start Practice` is
the one primary action and stays reachable without scrolling through unrelated
settings. Configuration changes do not alter the active profile or Library.
Each change immediately commits the normalized valid configuration as the next
Home preset. For example, choosing Full Game also persists `Any` as the phase
because a complete game starts at the initial position.

### Progress

Empty and populated progress are two states of the same destination, not
separate routes. Until the profile store exists, ordinary launches always show
the truthful empty boundary; the populated fixture remains available only for
design regression review.

- The empty state explains what will be recorded and offers `Start Practice`.
- The populated state leads with concise accuracy and response-time trends,
  then recent sessions.
- A session summary can route directly here after practice without losing the
  selected top-level destination.

### Game Library and Game Info

Library contains the searchable offline catalog and permanently owns
the Import PGN affordance. Selecting a game opens Game Info. A fixed action area
at the bottom offers two deliberate routes:

- `Practice This Game` immediately starts that game with the remembered Home
  settings displayed in the button.
- `Customize…` presents the existing Practice configuration in a dismissible
  sheet, with the selected game clearly fixed for that session. Cancel returns
  to Game Info without starting practice.

Search draft, applied search, scope, selected game, and Game Info intent are
owned above the adaptive shell. Folding, rotating, resizing, and switching
between compact tabs and a regular sidebar preserve that browsing context.
If only the list fits beside the app sidebar, its search bar stays at the
top of that pane. It shares the same draft and filtering as the search
control in the compact and two-column layouts.
Game Info appears inline where both columns fit, or as a push in one column;
Back explicitly returns to the retained filtered list. These browsing values
are in-process state, not a new persisted profile format or cross-device sync.

Configuration choices changed in that sheet become the normal remembered Home
preset, just like changes made from the top-level Practice destination. The
selected game itself remains a one-session constraint, so a later Home start
returns to random eligible catalog selection.

The bundled catalog provides 5,000 recent games, including the two original
starter games. Library identifies bundled games neutrally by opening and
stable game number rather than shipping player usernames. Search copy is
`Opening or game number`.

Personal PGN import adds private learner-supplied games to the Library. The
scope control switches among All, Included, and Imported without turning imported
games into a separate top-level destination. Imported games retain their source
metadata privately, remain usable through the same Practice This Game and
Customize routes, and participate in random eligible practice selection.
Deleting an imported game also remembers the deletion so a stale copy cannot
restore it when iCloud reconnects. Deliberately importing it again is allowed.

Game Info contains stable game number, result, event/date when present, ratings,
opening, time control, and coverage features.
Shipped catalog records omit player usernames. Private source identifiers remain
in catalog metadata for provenance and maintenance, while Lichess and CC0 are
credited centrally in Settings > Acknowledgements rather than through per-game
external links.
Its presentation depends on context:

- pushed from Library on iPhone
- pushed from Library when the actual iPad or Mac pane cannot comfortably
  fit both the game list and Game Info, including iPad mini portrait with
  the main sidebar visible
- shown in Library's detail column on sufficiently wide iPad and Mac panes.
  Mac keeps the current column layout during a resize and switches when
  the drag ends, retaining the selected game
- shown as a sheet from Training or Session Summary so the current practice
  journey remains intact

Game metadata stays off the active training surface except for the current move
number and the explicit `Game Info` command.

### Permanent Import PGN affordance

`Import PGN…` lives in the Library toolbar on every platform and in the Mac
File menu. The compact iPhone toolbar may use the system import symbol, but its
accessibility label and presented title remain `Import PGN`. No entry point
requires a purchase or restore.

Activating it opens an `Import PGN` sheet with one
temporary text editor. The learner can paste PGN text or choose a `.pgn` file;
file selection only places the file's contents in that editor and never saves
implicitly. The explicit `Import` action processes the editor's current text,
including multiple games in one input. The app parses and semantically replays
every mainline before saving anything, rejects malformed, illegal,
setup-position, and unsupported-variant games, skips exact duplicates, and
reports how many games were added. A successfully processed import clears the
editor while leaving the sheet open for another file or paste. A validation or
read failure keeps the current editor text available. The editor has a stable
height and scrolls internally so its surrounding actions never move below a
long game. The sheet's dismissal control is an upper-right checkmark on iPhone
and iPad and a lower-right `Done` button on Mac; it discards only unimported
staged text.

Imported games are separate from practice history and survive Reset
Statistics. Each game is an independently coordinated private document in the
app's iCloud container, with the same private local fallback and later
promotion policy as the Fluency Profile. They do not appear as user-managed
iCloud Drive files. Library offers a confirmed Delete action for imported games
only.

## Play & Record Journey

Enter from Home or the Mac Practice menu. Start or resume one device-local,
untimed game. Pause saves it and shows Resume Game, Save & Exit (Home),
New Game and Abandon Game. Done on a result shows View Result, New Game
and Remove Saved Game. A saved game is shown before setup on reentry.
New Game opens a draft; Cancel returns to the saved game. Replacing or
removing the saved game requires explicit confirmation; neither affects
an exported PGN or a Library copy. Neither mode creates exercises or
feeds Progress. For a suspended game, resume from the last committed move,
not an unsubmitted edit. Review uses its own cursor. Otter corrections
replace the continuation after the reviewed position.

- **Play Against Otter:** choose White, Black or Random. Otter opens if you
  play Black. Enter SAN only. Verify Position shows the board
  temporarily. Optional speech announces the reply; Arasan reports only
  an evaluation, never a move. Advanced Options in setup and Game Options
  let you match Otter’s rating or specify your own and change move variety.
  Arasan is off by default. Live and On Demand can show an exact tablebase
  result for a covered ending; otherwise the score is an estimate.
  Change opponent settings on your turn. Take Back removes your last move and any reply.
  You can resign, claim a draw when eligible or start a rematch after a result.
- **Record a Game** accepts both players’ moves via SAN or board without
  engine assistance. Tap a move to review its resulting position. Correct
  that move from the preceding position. More contains insertion, deletion
  and explicit replacement of the continuation. The starting position has
  no move actions. Go to Move selects a row without moving the live board.
- **Review Changes** keeps the original game intact until a legal edit
  is saved. Repair the first blocked move, revisit an earlier correction,
  or undo one draft action. Cancel offers Keep Editing or Discard Edits.
  Choose whether to keep a manual result or reopen when valid. Forced
  outcomes take precedence. Undo and Redo on the live sheet still act
  on one half-move.
- **Annotate** attaches one mark to a recorded move. It saves immediately
  on the committed line with a separate Undo action, or stays in an open
  draft until Save Changes.
- **Flip Board:** change the perspective for this game from the recording
  board or Verify Position, including Otter review. A new game starts
  from White's side for recording or the player's side against Otter.
- **Defaults:** remember the last started mode on this device, separate
  notation choices, recorder input method and the last accepted Otter settings
  (including speech, side and score). Random chooses again at each start.
- **Opening:** both modes show the last recognized opening and ECO code.
  Reviewing an earlier position shows the full name through that move only.
  Export includes the opening tags when known.
- **Notation:** Relaxed permits omitting a final check or mate suffix; Strict
  requires exact SAN. An invalid entry stays editable and does not advance.
  Neither choice affects practice grading.
- **Result:** copy a finished recording as PGN. Both modes can export a
  PGN via the native save panel or confirm Save to Library
  for a finished game with moves. A Library copy follows normal imported-game
  validation, duplicate checks and private sync. The local game is not moved.
  If the active storage account changed, return Home before retrying a copy.

See [Play & Record architecture](PlayAndRecordArchitecture.md) for storage
and engine boundaries.

## Focused Practice Journey

### Training

Training replaces the browsing shell for the duration of a session. Tabs and
the sidebar are hidden because they would compete with the board and permit an
unsafe accidental departure.

Permanent controls:

- `Pause` at the leading edge of the training toolbar
- current move/session progress in the toolbar or title area
- `Game Info` at the trailing edge
- the board and current exercise as the content focus
- a one-line, horizontally scrolling move strip attached directly below the
  board at exactly the board's width; it follows the current move and keeps the
  active answer redacted
- prompt and answer controls in the same visible training composition
- a square-cornered response deck that matches the board width when the complete
  stacked stage fits; on a shorter ordinary iPhone it may use the keypad's
  minimum usable width beneath a slightly narrower centered board to keep it on the
  same screen, while side-by-side layouts keep the response column independently
  sized when additional width would add only empty space
- for typed Board-to-SAN on iPhone and iPad, the app keypad is the required
  touch-only input surface; when an external keyboard is detected, a compact
  `Show Keypad` or `Hide Keypad` override may change which controls occupy the
  fixed response deck without changing the board or clearing the answer

Mixed practice alternates the task within this same fixed composition. From a
White perspective, the learner reads and plays White's SAN and then watches and
records Black's source move. From a Black perspective, the learner watches and
records White and then reads and plays Black. The focused modes grade only the
selected side's ply while the app presents the opponent's ply automatically.
Switching between Read & Play and Watch & Write must not move or resize the
board, move strip, or response deck.

Training has no standard Back button. Escape pauses on Mac; touch platforms use
the visible Pause control. External-keyboard discovery determines the keypad's
automatic presentation. Touch-only iPhone and iPad training never instantiates
Apple's software keyboard, and an attached keyboard feeds the same SAN buffer
through a software-keyboard-suppressed entry surface that acquires focus when
the training view first appears. The visible attached-keyboard hint is simply
`Type SAN`. Automatic move presentation uses a brief centered activity
indicator without transient visible status prose. The fixed stage adapts from actual pane
geometry; only a deliberate answer presentation may scroll when the complete
board and response deck cannot physically coexist.

The standard SAN keypad remains the first choice. When only height is
constrained, a four-row variant moves castling/promotion into a labeled Special
menu. Narrow answer regions use six columns and five rows with the same menu.
Both retain 44-point keys and the shared SAN buffer; the layout is chosen from
session-wide requirements, not the transient Mixed direction or feedback.
Truly constrained and accessibility-sized stages retain the deliberate Answer
page. That page dismisses automatically when the main stage can again contain
both surfaces, without submitting or clearing an unfinished answer.

On iOS 27.1 and later, active division reserved regions and their clearance
margins keep the entire board/move-strip module clear of the fold. Responses
occupy the other usable region: trailing in a book layout, below in a tabletop
layout. If that composition cannot fit, the board and separate Answer page
each stay within a usable region. Inactive folds do not alter the ordinary
geometry-driven composition. OS 26 support and the Mac layout path remain.

### Pause and safe early exit

Pause is a contextual sheet on iPhone and a compact modal presentation on iPad
and Mac. Automatic opponent presentation stops before the sheet appears.

The sheet contains:

- `Resume Practice` as the primary action
- `End Practice` as an equal-size secondary action
- reassurance that completed exercises are kept and the unanswered current
  exercise is not recorded

Both actions remain pinned in the sheet's bottom action area while descriptive
content adapts or scrolls, so neither action is clipped at the default iPad
presentation height.

Ending an untouched session is a cancellation: it returns to the browsing
screen from which practice began, shows no zero-value summary, and creates no
recent-session history. Once the learner has made an attempt or completed an
exercise, the existing safe early-exit summary remains available; only completed
exercises become durable profile history.

Ending after an attempt proceeds to Session Summary.
This makes the saved result visible and prevents an ambiguous destructive
dismissal. Interactive dismissal of Training is disabled; dismissing the Pause
sheet means resume.

This `Resume Practice` is strictly an in-session pause action. Normal
background/foreground transitions retain the live process state. Unlike a
scoresheet, an unfinished practice session is not restored after process
termination. `Start Practice` always begins a fresh session.

### Session Summary

Session Summary succeeds Training in the same focused journey. It is concise
whether the configured session completed or ended early. It reports completed
full-move rounds and completed exercises separately when Mixed makes those
counts differ, and it remains truthful when the session ends midway through a
round. An early summary says `Practice ended` and shows each count against its
planned total. A displayed but unanswered move is not a completed exercise.
Revealing resolves the exercise without correctness credit. Ending after the
last exercise is resolved still completes the session, even if the last
feedback or automatic reply is still pending. The metric card always reports
Rounds, Exercises, First try, Attempts, and Revealed; zero values remain visible
so sessions are directly comparable.

Permanent actions:

- `Done` returns to Home and is primary
- `Practice Again` starts the same configuration
- `View Progress` returns to the browsing shell with Progress selected
- `Game Info` opens contextually without leaving the summary

The fixture presentation and summary metrics implement this structure. The route
does not assume that every configured exercise was completed.

## Settings And Profile Status

Settings is deliberately sparse. Task-specific choices remain in Practice,
where they are used and remembered automatically. Game options belong in
Play & Record. The Settings hierarchy is:

- **Game Library:** included game count and offline availability; directs
  learners to Import PGN in Library
- **Storage:** automatic private local/iCloud status, saved exercise count, and
  recent-session count
- **Display:** device-local appearance and board coordinates
- **Practice Data:** the confirmed Reset Statistics action, which leaves the
  local scoresheet and Library intact
- **About:** version, acknowledgements (including Licenses & Source),
  privacy, and content attribution

Mode, perspective, answer method, phase, and session length are not duplicated
as Settings controls; the most recent valid choices in Practice immediately
become the next Start Practice configuration. Keypad visibility is likewise controlled in the
typed training surface rather than duplicated as an app-wide setting.

There is no profile selector, public schema-version display, document browser,
or move control. The
app promotes a legitimate local fallback automatically when iCloud becomes
available. Settings reports that outcome without making the learner manage a
file. The destructive reset requires confirmation and a coordinated,
validated current profile. iCloud chooses that current whole-file version; the
app removes obsolete alternatives without record-level merging.

## Platform Placement

### iPhone

- A four-item system tab bar contains Home, Practice, Progress, and Library.
- Each tab owns a `NavigationStack` so pushed Library, Progress, and Settings
  details preserve their own history.
- A Settings toolbar button is available from the four root screens and opens a
  navigation sheet.
- remembered Start Practice and configured practice enter a full-screen focused journey;
  the tab bar is not visible during Training or Session Summary.
- Game Info and Import PGN use sheets when they are contextual; Game Info pushes
  when opened from Library.
- Primary actions use touch-friendly placement near the lower portion of a
  compact screen without moving the board into a scrolling container.

### iPad

- At regular width, a system `NavigationSplitView` sidebar contains Home,
  Practice, Progress, Library, and a visually separated Settings item. The
  sidebar uses a stable regular-width column instead of inheriting an arbitrary
  restored split.
- Library uses a list and detail column when its actual content pane can fit
  both usefully. At full-screen regular width, the game list opens at its
  supported maximum width and both Library columns are restored when the user
  returns to the destination. When the main sidebar leaves a narrower Library
  pane, selecting a game pushes to Game Info with standard back navigation
  rather than hiding the detail behind a column toggle. Progress uses the full
  detail area for its overview and recent sessions.
- In narrow multitasking widths, the shell collapses to the compact four-tab
  structure and toolbar Settings access rather than squeezing a permanent
  sidebar beside unusable content.
- Training replaces the split view and uses side-by-side board and exercise
  regions when width permits.
- Sheets and popovers use their native adaptive presentations rather than fixed
  desktop-sized panels.
- The app supports one main product scene. iPad multitasking support means the
  scene adapts correctly in Split View and Stage Manager sizes; it does not
  create two simultaneous Fluency sessions in separate app windows.

### Mac

- The main resizable window uses a bounded navigation sidebar for Home,
  Practice, Progress, and Library, plus a visually separated Settings action
  that selects Settings in the main detail area. Library uses a separately bounded
  game-list column beside Game Info in a persistent two-pane split. Ordinary window
  resizing cannot collapse the game list, selecting another game does not move
  the divider, and returning to Library restores both panes instead of allowing
  a previously extreme split to dominate the screen.
- Starting practice replaces the browsing split view inside that window with a
  focused, resizable Training surface. Completion or safe exit returns the same
  window to the browsing shell; `Done` selects Home and `View Progress` selects
  Progress.
- Settings uses the main window's existing detail `NavigationStack`. The
  standard App menu command, Command-Comma, Go menu, and separated sidebar row
  all select that same destination; Acknowledgements and Privacy push within
  it using standard back navigation.
- Menu commands expose the important actions, remain discoverable when
  unavailable, and become disabled when their prerequisites are unresolved.
- Standard focus rings, hover states, pointer interactions, Full Keyboard
  Access, toolbar behavior, and sidebar show/hide behavior are preserved rather
  than reimplemented.
- The app has one product window. It does not create separate Settings,
  browsing, or Training windows for the single active Fluency Profile.

## Mac Menu And Keyboard Command Map

| Menu | Command | Shortcut | Availability and result |
| --- | --- | --- | --- |
| App | Settings… | Command-Comma | Reopens the single main window and selects Settings outside the focused journey |
| File | Import PGN… | Shift-Command-I | Opens validated paste/file import when a profile is available outside Play & Record |
| Practice | Start Practice | Shift-Command-P | Reopens the single main window and starts a fresh session from the remembered configuration when the active profile is usable |
| Practice | Configure Practice… | None | Reopens the single main window and selects Practice |
| Practice | Play & Record… | None | Opens the saved game actions or first setup when storage is ready and no import is in progress |
| Practice | Pause Practice / Resume Practice | Escape | Toggles the contextual pause state during Training |
| Practice | End Practice… | None | Opens the safe early-exit choice; enabled only during Training |
| Practice | Game Info | Command-I | Opens metadata for the active source game |
| Practice | Replay Move | Command-R | Replays the current move when available |
| Practice | Show Answer / Show Move | None | Reveals the current notation or board move when available |
| Practice | Show Keypad / Hide Keypad | None | Toggles the optional app keypad during typed Board-to-SAN while the Mac keyboard remains active |
| Go | Home | Command-1 | Reopens the single main window and selects Home outside the focused journey |
| Go | Practice | Command-2 | Reopens the single main window and selects full configuration outside the focused journey |
| Go | Progress | Command-3 | Reopens the single main window and selects Progress outside the focused journey |
| Go | Library | Command-4 | Reopens the single main window and selects Library outside the focused journey |
| Go | Settings | Command-5 | Reopens the single main window and selects Settings outside the focused journey |
| View | Show/Hide Sidebar | System standard | Uses the standard split-view command |

Escape dismisses a non-destructive contextual presentation before it pauses the
underlying Training surface. End Practice has no single-keystroke shortcut so a
learner cannot leave accidentally. Menu labels change with state where doing so
clarifies the result. Command-N is intentionally not assigned because the app
does not create additional product windows or documents.

## Presentation And Back-Behavior Matrix

| Surface | Structural role | iPhone | iPad | Mac | Exit behavior |
| --- | --- | --- | --- | --- | --- |
| Welcome | Profile gate | Root | Root | Root window content | Continue only |
| Preparing Fluency Profile | Profile gate | Root | Root detail | Root window content | Automatic |
| Active Profile Unavailable | Blocking recovery | Root | Root detail | Root window content | Retry |
| Home | Browsing root | Tab | Sidebar detail | Sidebar detail | Remains root |
| Practice | Browsing root | Tab | Sidebar detail | Sidebar detail | Start enters Training |
| Progress | Browsing root | Tab | Sidebar detail | Sidebar detail | Remains root |
| Library | Browsing root | Tab/stack | Sidebar list/detail | Sidebar list/detail | Standard back within games |
| Training | Focused journey | Full screen | Replaces split view | Replaces split view | Pause only |
| Play & Record | Separate focused journey | Full screen | Replaces split view | Replaces split view | Return from review; Pause or Done to saved game actions; Save & Exit or Home to browsing |
| Pause | Contextual | Sheet | Adaptive modal | Modal | Resume or End Practice |
| Session Summary | Focused journey | Full screen successor | Focused successor | Focused successor | Done, repeat, or Progress |
| Game Info | Contextual/detail | Push from Library; otherwise sheet | Detail from Library; otherwise sheet | Detail from Library; otherwise sheet | Standard back/dismiss |
| Import PGN | Contextual utility | Sheet | Sheet | Sheet from toolbar/menu | Import or cancel |
| Settings | Utility | Navigation sheet | Sidebar detail | Sidebar detail | Standard dismiss/back or destination change |

## Requirement Crosswalk

| Product requirement | Permanent architectural decision |
| --- | --- |
| First launch | Automatic hidden profile preparation followed by Welcome |
| Profile placement | One app-managed profile; private iCloud when available and private local fallback only when iCloud is disabled |
| Home | First browsing destination with dominant one-action Start Practice |
| Start Practice | Home action that uses the displayed remembered configuration, bypasses configuration, and enters a fresh Training session |
| Full practice configuration | Stable Practice destination with five ordered dimensions |
| Training screen | Focused journey replacing tabs/sidebar, with an in-session keypad visibility override |
| Play & Record | One local scoresheet, separate from practice; explicit export or copy to Library |
| Pause and safe early exit | Leading toolbar Pause; modal Resume or End Practice; an untouched session returns to its launch screen, otherwise early exit proceeds to Summary |
| Session summary | Focused successor with Done, repeat, Progress, and Game Info |
| Progress with and without history | Two states of one Progress destination |
| Game Info | Library detail or contextual sheet without interrupting practice |
| Game library | Peer browsing destination with game list/detail |
| Permanent PGN Import affordance | Library toolbar plus Mac File menu; paste/file import sheet and Imported Library scope |
| Settings | Compact sheet, iPad detail, Mac main-window detail |
| Profile and storage status | Read-only status in Settings plus Retry-only unavailable-profile recovery |
| Native Mac menus and commands | App/File/Practice/Go/View command map above |
| iPhone intent | Four-tab touch-first shell and full-screen focused practice |
| iPad intent | Adaptive sidebar/list/detail shell that collapses in multitasking |
| Mac intent | Single resizable split-view window, integrated Settings, menus, shortcuts, focus, and pointer behavior |

## Implementation Contract

The app implements this structure with shared route types and Debug fixtures:

- `TabView` plus per-tab `NavigationStack` on compact iPhone layouts
- adaptive `NavigationSplitView` on regular-width iPad and Mac layouts
- separate focused practice and scoresheet journeys outside the browsing shell
- contextual sheets and details according to the matrix above
- integrated macOS Settings plus native `Commands`
- debug-only launch/state selection sufficient to inspect every fixture state

Later refinement may adjust a presentation when actual platform testing reveals a native
behavioral conflict, but changing a primary destination, moving Start Practice
behind configuration, making Training ordinary tab content, changing the
profile gate, or relocating Import PGN requires renewed architecture review.

The complete layouts, component styling, fixture states, accessibility review
presets, and responsive board composition are recorded in
[DesignSystem.md](DesignSystem.md). See [Validation.md](Validation.md) for
repeatable physical-device and accessibility review.
