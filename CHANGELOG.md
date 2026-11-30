# Changelog

All notable changes to Chess Notation Fluency will be documented in this file.

## Unreleased

### Added

- Fold-aware training on iPhone Duo: the board and answer controls occupy
  separate usable regions around an active crease, with native system margins.
- Geometry-driven compact and six-column SAN keypads retain full-size keys
  in constrained panes. Castling and promotion remain available through a
  labeled Special menu when the standard keypad cannot fit.
- Physical-keyboard typing now remains available while the app SAN keypad is
  visible on Mac and on iPad with an attached keyboard. Both input methods
  share the native answer field and buffer; keypad-visible typing accepts only
  its SAN alphabet, with native deletion and Return submission preserved.
- Added device-local Appearance (System, Light, Dark) and Board Coordinates
  (Hidden, Inside Board, Outside Board) settings. System appearance and
  outside-board coordinates are the defaults; an explicitly saved coordinate
  choice is preserved.

### Fixed

- Improved light-mode contrast for Pause, Game Info, and the empty SAN answer
  prompt. Keep keypad symbols, the answer readout, and move-strip notation
  readable at larger accessibility text sizes without shrinking touch targets.
- Library search (including pending text), scope, selected game, and Game Info
  intent survive compact/regular navigation-shell changes and resizing.
- A separate Answer page yields to the combined stage when unfolding or
  resizing makes room for both board and answers, preserving partial SAN.
- Consolidated the saved appearance setting and Debug design override into one
  window-level color-scheme decision, and passed that choice to mobile Settings
  and other app sheets.
- Initialized the training board with its saved coordinate placement and
  current exercise position to avoid a visible layout shift when a round opens.
- Aligned last-move highlights with the board squares when coordinates are
  displayed outside the board.
- Reset Statistics now presents an explicit Cancel action on iPhone and iPad.

### Changed

- Make the full 5,000-game offline catalog and personal PGN import available
  by default on iPhone, iPad, and Mac. Remove the paywall, purchase/restore UI,
  and StoreKit access checks without changing the catalog or migrating existing
  practice history, imported games, or preferences.
- Submitted version 1.2.0 (build 5) for iOS/iPadOS and macOS on October 29,
  2026 after local validation, signed archive/export inspection, and owner
  TestFlight practice/Library checks on all three platforms. Both versions are
  approved: macOS was verified Ready for Distribution in App Store Connect;
  the owner confirmed iOS/iPadOS approval by October 31, 2026. Automatic
  release after approval is enabled. Storefront propagation was not rechecked.
- Consolidated current documentation and removed completed planning, milestone
  sign-off, and superseded App Store candidate records. Validation procedures,
  privacy guidance, capture instructions, and future ideas remain in owning docs.

- Prepared version 1.1.0 (build 4) for iPhone, iPad, and Mac, advancing from
  version 1.0.1 (build 3). This is a local project version change, not an
  App Store upload or release.
- Changed the Home greeting to the name-neutral “Welcome!” so it does not
  address every person using the app as Mark. This is the 1.0.1 hotfix.
- Completed the version `1.0` App Store presentation and review package. The
  approved English (U.S.) copy, supporting URLs, categories, age rating,
  privacy response, review notes, one preview and six screenshots per platform,
  and the current Full Game Library review screenshot are saved in App Store
  Connect. The non-consumable and macOS version are staged for review; the iOS
  version is waiting for App Store Connect to finish preview processing. Manual
  release is retained, and no public App Review submission has occurred.
- Accepted version `1.0 (2)` as the final binary candidate after adding both
  processed platform builds to the internal `Owner Preflight` group and
  completing the exact TestFlight regression on iPhone, iPad, and Mac. Release
  presentation, representative practice, Library and purchase delivery, PGN
  import, iCloud synchronization, supporting screens, Light Mode, and
  VoiceOver passed. Public App Review submission remains pending.
- Uploaded the signed version `1.0 (2)` iOS/iPadOS and macOS archives to App
  Store Connect. Both uploads completed processing, both builds cleared export
  compliance as using none of the listed encryption algorithms, and both
  advanced to `Ready to Submit` before internal candidate testing. Neither has
  been submitted for public App Review.
- Removed the last Practice-screen design-fixture explanation from Release
  binaries while retaining it in Debug builds, and corrected the artifact gate
  so its string scan cannot mistake an early-pipe termination for a clean
  executable. Fresh signed build 2 iOS/iPadOS and Mac archives and local App
  Store Connect exports then passed signature, Production-iCloud entitlement,
  architecture, privacy, resource, and fixture-exclusion inspection without
  being uploaded.
- Completed the build 2 automated source-and-bundle gate on Xcode 27. The
  user-operated exhaustive 5,000-game audit passed, the remaining 125 Mac unit
  tests passed separately, both Release products built, and direct artifact
  inspection passed. Future gates can use the same efficient workflow: after
  the assistant verifies a same-revision manual audit result, setting
  `SKIP_EXHAUSTIVE_MAC_AUDIT=1` skips only that named test in the remaining
  validation script.
- Corrected the complete gate's stale StoreKit preflight. It now verifies the
  `$4.99` local fixture and the intentional shared-scheme Sandbox boundary
  instead of requiring the test fixture to be active for every Xcode launch,
  and its primary OS 27 simulator default is now `iPhone 18 Pro`.
- Corrected three OS 27 presentation regressions surfaced by the build 2 gate:
  Library search now stays available in the iPhone navigation bar, the paid
  Library actions use the accessible high-contrast prominent style, and the
  short-landscape response panel keeps its fixed-height keypad reachable in a
  content-sized scroll region. UI automation now also uses a coordinate-tap
  fallback for the OS 27 XCTest bridge when a visible enabled keypad control is
  incorrectly reported as non-hittable. The gate runs the system accessibility
  audit in a fresh XCTest invocation so accumulated simulator audit state from
  the long primary UI suite cannot make that system check intermittent. A
  narrowly scoped Xcode 27 contrast-audit exception covers only the enabled
  `Import PGN…` label after captured evidence confirmed white text on its fully
  opaque dark-teal prominent-button background.
- Advanced the intended App Store candidate from version `1.0 (1)` to
  `1.0 (2)` after the build 1 TestFlight distribution rehearsal and the Xcode
  27 project update. The public marketing version remains `1.0`.
- Adopted Xcode 27's recommended project settings and recorded the Step 28
  candidate path: rerun the complete gate, produce and inspect build 2 archives,
  finish the product page and accessibility presentation, replace the stale
  `$1.99` in-app-purchase review screenshot, and stop for approval before public
  App Review submission.
- Revised the launch price of the one-time `Full Game Library` unlock from
  `$1.99` to `$4.99` in the local StoreKit configuration and App Store Connect.
  The app itself remains free with two starter games, and the product remains
  unsubmitted for public App Store review.
- Completed Step 27 release preparation. Signed iOS/iPadOS and Mac Release
  archives and local App Store Connect distribution exports passed signature,
  entitlement, identity, architecture, privacy-manifest, embedded-framework,
  Release-only resource, and 5,000-game catalog inspection. The exported
  archived iOS app installed on physical iPhone and iPad; hands-on practice,
  entitlement, version, and Release-presentation checks passed on both. The Mac
  archive and local export passed launch and representative workflow smoke
  checks. No build was uploaded or submitted; Step 28 remains the explicit
  distribution boundary.
- Configured the production `Full Game Library` non-consumable in App Store
  Connect under Apple ID `6810321392`, with the established product identifier,
  the then-current `$1.99` United States price, all-region availability, English
  localization, and review information. The saved product remains at Prepare for Submission;
  it has not been added for review. Family Sharing was enabled after the
  separately required irreversible-action confirmation and verified after a
  full App Store Connect reload. A dedicated two-account United States Sandbox
  Test Family is configured with purchase sharing enabled; its credentials are
  intentionally kept out of source control. Physical-device Sandbox validation
  confirmed the organizer purchase on iPhone and a Family Sharing restore on
  iPad, with all 5,000 games available to the family account.
- Removed the local StoreKit test configuration from the shared Run scheme so
  ordinary physical-device launches use Apple's Sandbox environment. The
  configuration remains in the project for explicit local StoreKit testing.
- Added a concise SwiftChessTools acknowledgement with Swift Package Index and
  GitHub links, plus brief SwiftChessTools and Lichess credits in the native Mac
  About panel.
- Added the approved live Privacy Policy and Support destinations to the app's
  About area while retaining the concise in-app privacy summary.
- Added the application privacy manifest declaring app-only preference access
  (`CA92.1`), no tracking, and no collected data types. Recorded the Step 27
  source/dependency privacy audit that supports the published App Store privacy
  answer.
- Configured the release platforms for minimum-privilege file access. iPhone
  and iPad retain the private iCloud document-container entitlements, while Mac
  now uses a separate entitlement file with the same iCloud container plus App
  Sandbox and read-only access to learner-selected PGN files. The complete gate
  now verifies both entitlement sources and Xcode's platform routing. Signed
  generic iPhone/iPad and arm64 Mac Release builds, embedded provisioning and
  compiled-entitlement inspection, a direct sandboxed Mac PGN-selection check,
  and all eight imported-game tests passed.
- Created the single App Store Connect record for `Chess Notation Fluency`
  under Apple ID `6809233054`, with iOS/iPadOS and macOS sharing the locked
  bundle identifier and version `1.0` universal-purchase structure.
- Locked the version 1 release identity: `Chess Notation Fluency` version
  `1.0 (1)`, bundle identifier `com.trickfest.ChessNotationFluency`, and the
  existing `Full Game Library` non-consumable product identifier and the
  then-current `$1.99` price decision. The
  production App Store record and price-point configuration remain later Step
  27 account-side work.
- Completed the Step 26 physical-device and workflow review. The user approved
  all seven concise iPhone, iPad, Mac, lifecycle, iCloud, personal-PGN, and
  Reset Statistics groups, then verified the purchase-delivery, Library-scope,
  and friendly-piece-reselection fixes that followed the initial review.
- Kept the Game Library on its default All scope while previously imported
  games finish loading. A successful new PGN import still switches directly to
  Imported so the newly added game is easy to find.
- Corrected Full Game Library delivery so a verified purchase or restored
  transaction unlocks the catalog before the transaction is finished. Startup
  now treats StoreKit's current entitlements as the sole access authority, and
  Restore Purchases uses a short bounded current-entitlement retry after sync
  instead of allowing an old historical transaction to conceal a revoked or
  no-longer-shared purchase.
- Completed the Step 25 cross-platform automated gate. The gate now builds and
  inspects both Release products, runs the platform-independent all-5,000-game
  every-move distractor audit exactly once on Mac, verifies that StoreKit and
  design fixtures do not leak into Release bundles, and checks the catalog in
  its actual embedded core-framework location. The audit exposed and fixed a
  lowercase b-file capture-promotion grading defect. A Mac Library regression
  now measures the real detail-column space instead of its one-point presence
  marker. All primary/compact iPhone, iPad, Mac unit/UI, Release-build, and
  shipped-artifact evidence passed on August 31, 2026.
- Implemented the Step 24 accessibility candidate across the integrated app.
  Semantic labels, values, hints, heading traits, selected-state descriptions,
  color-independent feedback, adaptive button contrast, Dynamic Type layouts,
  reduced-motion behavior, touch targets, physical-keyboard controls, and
  VoiceOver's announced longer `Correct` dwell now share an explicit contract.
  Physical-device detection now supplements SwiftUI's VoiceOver environment,
  and a high-priority `Correct` announcement covers both keypad submission and
  multiple choice. Session Summary focuses its result heading, while invisible
  state markers remain available only to Debug UI-automation launches and are
  absent from ordinary Debug and Release accessibility hierarchies.
  VoiceOver now spells every visible SAN fragment character by character,
  including punctuation, across prompts, move history, answer choices, input,
  and revealed feedback. Watch & Write gives automatic and replayed board moves
  a nonvisual physical description without dictating the SAN answer, and keeps
  the resulting read-only board available for square-by-square exploration.
  Each new Read & Play exercise moves VoiceOver focus to its spelled-out move
  instruction instead of allowing the adjacent Reveal Move action to lead.
  Read & Play never places a full-frame accessibility container around an
  interactive board and instead exposes the reusable board's native spatial
  square controls directly to touch exploration. Hands-on review on a physical
  iPhone then used VoiceOver to announce squares, select source and destination
  controls, make repeated moves, and complete a full three-round Read & Play
  exercise.
  Focused iPhone and iPad system audits and appearance/layout checks pass;
  deterministic Mac large-text, keyboard, geometry, Settings, and VoiceOver-
  dwell checks pass. XCTest's noisy macOS SwiftUI system-audit-only cases are
  explicit skips and are covered by the pending hands-on checklist instead.
- Aligned the Practice direction symbols and selection indicators to the title
  row so descriptions with different line counts remain visually consistent on
  a landscape iPad.

- Implemented Step 23 personal PGN import as a Full Game Library feature. The
  app accepts pasted text or a selected `.pgn` file, validates and replays every
  standard-position mainline through `ChessCore`, skips content-identical
  duplicates, derives notation coverage and eligible practice checkpoints, and
  stores each accepted game independently in private iCloud-backed app storage
  with local fallback. Library now provides All, Included, and Imported scopes;
  imported games retain private source metadata, work with the existing
  Practice actions, survive Reset Statistics, and have a confirmed Delete
  action.
- Refined Step 23 review behavior: iPhone and iPad open Import PGN at its useful
  large height, Library search waits for a brief typing pause before filtering
  the 5,000-game catalog, the in-list Import PGN action now precedes the game
  collection, and internal fixture brushes are compiled out of non-Debug
  builds while remaining available for development review. The Debug catalog
  now contains 35 current states, including deterministic PGN import success,
  duplicate, and validation-error results plus current Storage terminology.
  File selection now stages the selected PGN in the same temporary editor as
  pasted text; only the explicit Import action validates and saves. Successful
  processing clears the editor without dismissing the sheet, failures retain
  the staged text, the editor stays a fixed internally scrolling height, and a
  platform-adaptive dismissal control uses an upper-right checkmark on iPhone
  and iPad and a lower-right `Done` button on Mac.
  The user completed hands-on review and approved Step 23 on August 24, 2026.
- Polished the shared Home, Game Info, Settings, and Acknowledgements surfaces:
  Home now opens with the single sentence `Practice notation with real games.`,
  redundant catalog-inclusion copy and internal profile rows are gone, Storage
  reports only useful persistence facts, and the concise Lichess credit includes
  the existing CC0 attribution plus a Support Lichess link. Mac Settings now
  stays in the single main product window, while the standard Settings command,
  Command-Comma, and the separated sidebar row all select that destination;
  Acknowledgements and Privacy use ordinary in-window navigation. The user
  approved the completed Step 22 polish pass on August 23, 2026.
- Established the complete current Fluency Profile document as strict public
  schema version 1. Missing, version-zero, incomplete, and future-version
  documents are rejected without development-era migration defaults. The
  public profile starts on a clean private document path, leaving unreleased
  development profiles outside the active profile contract.
- Added selected-game practice from Library Game Info. `Practice This Game`
  immediately uses the remembered setup shown on the action, while
  `Customize…` reuses the existing Practice configuration with that game fixed
  for one session. The game constraint is not persisted, so ordinary Home
  practice remains random.
- Recorded Step 21 as complete after hands-on functional approval on August 23,
  2026. Copy refinements remain deliberately deferred to Step 22 application
  polish; no repeat complete cross-platform gate was requested.
- Centralized Lichess database and CC0 attribution in Settings
  Acknowledgements, removed public per-game source links while retaining private
  provenance metadata, and made every Import PGN entry point unavailable until
  the one-time Full Game Library entitlement is unlocked.
- Implemented the Step 21 shipping model with exactly two fully capable starter
  games and a 5,000-game anonymized offline catalog curated from July 2026
  standard rated Lichess games. All selected games have both ratings at or
  above 1600; the catalog spans 961 opening labels and retains ratings, result,
  date, opening, time control, and source URL without shipping player names.
- Replaced 48 individual development PGNs with a lightweight versioned manifest
  and an 18.1 MB packed PGN resource. Runtime eligibility and Library search
  load metadata only, and selected games are decoded from validated byte ranges
  on demand. Compact Library rendering is lazy so thousands of rows remain
  responsive.
- Added the reproducible streaming Catalog Curator pipeline, deterministic
  identity removal and deduplication, starter/full eligibility assignment,
  integrity checks, audit/coverage reports, and curator tests.
- Added StoreKit 2 ownership for the non-consumable `Full Game Library`, with a
  initial $1.99 local configuration, verified entitlement loading, purchase,
  pending, cancellation/failure, restore, transaction-update, refund/revocation, offline
  cached-entitlement, and Family Sharing behavior where Apple supplies it.
  Settings and Library expose restrained purchase/restore paths, while the
  Fluency Profile remains outside purchase authority. App Store Connect setup
  remains separately authorized.
- Recorded Step 20 as complete on August 22, 2026. The user accepted sustained
  hands-on intended use and explicitly waived another complete cross-platform
  gate after the recent passing Step 19 gate.
- Made the private iCloud profile more responsive without changing its
  automatic upload model. Launch and foreground activation ask iCloud for the
  latest remote version only while the learner is browsing. Active practice and
  Session Summary deliberately defer that refresh, and the app does not
  continuously observe its own local profile writes. Offline fetch failures
  remain nonfatal and no sync-status interface has been added.
- Implemented the narrower Step 20 policy: accept iCloud's coordinated current
  profile as the whole-file winner, validate it, mark noncurrent
  `NSFileVersion` conflicts resolved, and remove obsolete versions without
  ranking or merging their records. Invalid current profiles are preserved for
  Retry without cleanup. A stale offline device may later restore old history,
  in which case reset can be repeated after synchronization.
- Activated the confirmed live Reset Statistics action. It re-reads and
  validates the current profile, refuses active-practice or failed-verification
  requests without deleting history, clears detailed exercises and recent
  sessions, preserves profile identity and remembered practice choices, and
  advances the current generation for bookkeeping.
- Replaced the remaining history-backed Home and Progress placeholders with
  profile-derived trends and breakdowns for answer method, Mixed/focused mode,
  exercise direction, perspective, notation features, and error categories.
- Renamed the Progress error-category section to `Mistake patterns`. Ending an
  untouched practice session now returns to its launch screen without showing
  a summary or creating a zero-of-zero history entry.
- Practice choices now become the remembered Home preset as soon as they are
  changed, including Full Game's normalization to the initial-position phase;
  starting a session is no longer required to save the setup.
- Implemented Step 19 as one automatic, hidden Fluency Profile rather than a
  user-selected local/iCloud document. The app uses private iCloud storage when
  available, falls back to private device storage only when iCloud is disabled
  or signed out, reopens the same profile automatically, and promotes a local
  profile after iCloud becomes available without exposing a Files/Finder
  document or location picker. If iCloud later becomes definitively unavailable,
  the validated active/downloaded profile is carried into Application Support
  and reconciled with any preexisting local history before it becomes active.
- Added coordinated atomic profile writes with round-trip verification after
  each completed exercise, completed or early-ended session, and remembered
  practice update. Progress, Settings, and summaries now read actual durable
  history. Temporary iCloud uncertainty blocks replacement-profile creation and
  offers Retry, preserving the single-history contract.
- The complete Step 19 automated gate and signed-device checkpoint passed on
  August 21, 2026. Hands-on review confirmed iPhone-to-iPad-to-Mac history
  synchronization, offline iPad practice followed by reconnection sync, and
  accurate session, exercise, attempt, and progress totals. The disruptive
  sign-out/reenable and temporary-unavailability paths were accepted through
  focused automated coverage rather than forced on the user's iCloud devices.
- Added deterministic protection for independently created local and iCloud
  profiles: the copy with the latest app-recorded history timestamp wins, with
  UUID ordering as the exact-timestamp tie breaker. The winner is validated and
  verified in iCloud before the losing local copy is removed. Step 20 leaves
  this independent local-versus-iCloud reconciliation unchanged; its
  current-version cleanup applies only to alternatives of the same iCloud
  document.
- Simplified first launch and profile recovery by removing explicit create,
  open, move, and storage-choice surfaces. The preserved Debug catalog now has
  35 states covering automatic preparation, welcome, unavailable/retry,
  current local/iCloud Settings representations, and deterministic PGN import
  success, duplicate, and validation-failure results.
- Step 18 introduced the Fluency Profile domain with a schema-versioned JSON
  contract, detailed per-exercise and recent-session records, stable record
  identifiers, legacy-schema defaults, and statistics rebuilt entirely from
  detailed records. Step 19 now persists those records through the automatic
  private profile store described above.
- Added reset-statistics domain safety: reset clears detailed history rather
  than cached totals, preserves profile identity and remembered practice
  choices, rejects stale-profile and active-session requests, and advances the
  current profile's history generation for bookkeeping. Step 20 now activates
  the visible action after validating iCloud's current representation;
  generations do not rank same-document iCloud conflicts.
- Expanded the bundled offline catalog from four to 48 complete CC0 Lichess
  games. Runtime catalog loading now parses lightweight manifest/header metadata
  and replays only the selected practice game, while a focused integrity audit
  still replays all 48 games and validates every feature and phase checkpoint.
  Hands-on review and the complete cross-platform validation gate passed on
  August 20, 2026, completing Step 17.
- Connected ordinary Home, Library, Game Info, Progress, and Settings to live
  catalog/current-session truth: Library searches and browses all included
  games, Game Info shows retained ratings/provenance/phase coverage, and
  Progress/profile surfaces remain explicit empty boundaries until Fluency
  Profiles exist. The permanent Import PGN explanation and future Reset
  Statistics location are present without pretending either feature works yet.
- Stabilized regular-width browsing columns. Full-screen iPad Library now opens
  its game list at the supported maximum width, while Mac keeps the main
  navigation sidebar and Library game list within readable bounds. The Mac
  Library uses a persistent two-pane split, so routine window resizing cannot
  collapse the game list, and changing the selected game no longer causes the
  divider to jump from its initial position; both panes also remain present
  after navigation. When the actual Library pane is too narrow for useful
  list-and-detail columns—even if the enclosing iPad still has a regular size
  class—selecting a game now pushes directly to Game Info instead of leaving
  the detail hidden behind a column toggle.
- Added a visually separated Settings row to the Mac browsing sidebar. It
  selects the same main-window destination as the application-menu command and
  Command-Comma, keeping Settings discoverable without opening a utility
  window.
- Kept Mac Go-menu navigation available while the singleton main window is
  closed so Home can reopen the window and profile resolution can resume,
  avoiding a menu-only launch deadlock during restoration and UI testing.
- Widened the Session Summary metric card to the standard readable-content
  width so five-metric Mixed summaries keep labels such as `Exercises`
  readable on iPad instead of forcing an awkward mid-word wrap.
- Clarified Read & Play by removing the duplicated SAN from the response-bar
  row and placing it directly in the board instruction, such as `Move the piece
  to e4`. The instruction is more prominent across platforms—with an additional
  size increase on Mac—and its canonical SAN is highlighted in the shared teal
  accent while the pointing-hand symbol and move-strip notation remain intact.
- Implemented Step 16: Home now uses remembered `Start
  Practice`; Customize Practice adds Mixed, full-move rounds, and Full Game;
  practice configurations gained local persistence; Practice Again avoids
  the previous game when possible; and unfinished sessions are never restored
  after process termination. Hands-on review and the complete cross-platform
  validation gate passed on August 19, 2026.
- Alternated SAN-to-Board selected-side exercises with Board-to-SAN opponent
  exercises in Mixed practice while reserving stable fixed-stage geometry,
  enforcing initial-position Opening starts, and reporting rounds, exercises,
  and per-direction results truthfully.
- Squared the fixed response deck so its outer surface aligns with the chessboard
  and no longer clips edge controls. It matches the board width whenever the
  complete stacked stage fits; on a height-constrained standard-size iPhone it
  may use the keypad's minimum usable width so it stays on the same screen
  instead of requiring an `Open Answer` step. Side-by-side iPad and Mac layouts
  retain an independently sized response column.
- Gave the attached-keyboard toggle its own contained 44-point surface and more
  breathing room from the SAN field and recovery actions. Replay and Reveal are
  now consistent icon-only controls on every platform, with descriptive
  VoiceOver labels and pointer help preserved. After reveal, the highlighted
  answer-detail icon stays in Reveal's original slot instead of jumping across
  Replay.
- Made the pause sheet's `Resume Practice` and `End Practice` actions equal in
  size and pinned them in an adaptive bottom action area so the secondary action
  cannot be clipped by the default iPad sheet height.
- Simplified automatic source and opponent presentations to a centered activity
  indicator with no transient visible copy, while preserving the brief pacing
  pause and a descriptive accessibility label.
- Made `Done` and `Practice Again` equal-size summary actions, strengthened the
  secondary action's dark-mode affordance with the shared accent, and reduced
  the attached-keyboard hint to `Type SAN`.
- Replaced the scroll-assisted training composition with a fixed practice stage:
  standard training keeps the board, current task, answer controls, and recovery
  actions visible without vertical scrolling, and the board does not resize as
  input, correction, reveal, or advancement state changes.
- Replaced the vertical scoresheet on the active training stage with a compact,
  one-line, horizontally scrolling move strip attached directly below the
  board at exactly the board's width. It follows the current move, keeps future
  SAN redacted in both visible and accessibility content, and does not consume
  additional vertical space as the game progresses.
- Made the app-owned SAN keypad the required touch-only typed-input surface on
  iPhone and iPad, with submission integrated into its stable five-row deck.
  Physical-keyboard entry remains available when hardware is connected, and Mac
  retains its native keyboard-first path.
- Made focused practice resolve from the actual available pane rather than a
  device category, selecting fixed stacked, side-by-side, short-wide, or
  dedicated-answer presentations for narrow, split, resizable, and future
  foldable-sized panes. Accessibility layouts may use the deliberate answer
  presentation instead of shrinking or crowding essential controls.
- Made permanent Mac navigation and practice commands reopen the app's single
  main window when it has been closed, without reintroducing multi-window
  training state.
- Adapted Practice to the actual available iOS pane: direction choices share
  one row whenever they fit on iPhone or iPad, comfortable or compact vertical
  density is selected from the available height, and scrolling remains the
  fallback. Narrow panes, accessibility text sizes, and Mac retain the ordered
  vertical direction layout.
- Tightened compact multiple-choice exercises so each new prompt brings its
  complete answer grid into view, answer and recovery controls use less visual
  height without shrinking their touch targets, and the redundant choice
  instruction no longer occupies the footer.
- Streamlined routine exercise feedback to one brief `Correct` confirmation
  followed by automatic advancement, while retaining concise targeted coaching
  for wrong answers and explicit pacing after `Show Answer` or `Show Move`.
- Removed Apple's general-purpose software keyboard from focused iPhone and
  iPad training. Touch input uses the fixed app keypad, while an attached
  keyboard feeds the same visible SAN buffer through a software-keyboard-
  suppressed entry surface that acquires focus even when the keyboard is
  already attached at launch. Showing or hiding the app keypad preserves the
  partial answer and fixed stage.
- Rebuilt the SAN keypad as a stable five-row deck, with wide untruncated castling
  shortcuts, single-line promotion and editing controls, and reliable touch
  targets across iPhone, iPad, and Mac layouts.
- Distinguished exercises resolved with `Show Answer` or `Show Move` from
  correctly answered exercises so they receive no false first-try credit and
  appear separately as `Revealed` in the live session summary. The metric stays
  visible as zero when no answers were revealed, keeping summaries consistent.

### Added

- An offline Swift `CatalogCurator` that filters an official Lichess archive,
  emits complete candidate PGNs plus reviewable manifest entries and phase FENs,
  and keeps future catalog additions independent of practice-session code.
- Automatic per-build Debug identities combining a UTC timestamp with a short
  random token, shown discreetly on Home and in full alongside the canonical
  version in About without modifying tracked source or App Store numbering.
- Universal SwiftUI application scaffold for iPhone, iPad, and Mac.
- App-owned `ChessNotationFluencyCore` framework plus unit and UI test targets.
- Local `../SwiftChessTools` dependency using `ChessCore` and `ChessUI`.
- Reserved fixture, bundled-content, and test-resource directories.
- Repeatable cross-platform `Scripts/validate.sh` gate.
- Approved Step 4 information architecture covering launch and profile routing,
  the browsing and practice journeys, platform adaptations, and native Mac
  commands.
- First fixture-driven design vertical slice: onboarding/profile placement,
  adaptive iPhone/iPad/Mac navigation, Home and practice configuration,
  Board-to-SAN training with a `ChessUI` board and app-owned SAN keypad, pause,
  summary, Progress, Library, Game Info, Settings, and the future PGN Import
  explanation.
- Native Mac Settings scene plus File, Practice, and Go commands for the
  prototype routes.
- Complete 35-state design catalog and debug browser spanning launch/profile,
  browsing, training, feedback, completion, and summary presentations.
- Board-to-SAN keyboard, app-keypad, and multiple-choice fixtures plus
  SAN-to-Board fixtures for White and Black across opening, middlegame, and
  endgame examples.
- Apple-native design-system and sign-off documentation, appearance and
  accessibility review presets, adaptive training layouts, and coherent
  `ChessCore`-verified sample positions.
- UI coverage for the complete state catalog, primary fixture journeys,
  appearance presets, compact and large iPhones, and representative iPad
  portrait/landscape layouts.
- Apple Icon Composer application icon for iPhone, iPad, and Mac.
- Cross-platform validation assertions for the generated iPhone, iPad, and Mac
  icon resources and bundle declarations.
- Reproducible unsigned Mac source-validation build that does not require
  background access to a developer signing certificate.
- Fidelity-first application-icon artwork derived directly from the selected
  concept reference rather than an interpreted redraw.
- Completed the mandatory Step 7 hands-on design review for iPhone, iPad, and
  Mac, authorizing implementation through the first functional learning-loop
  checkpoint.
- Four-game, data-driven Lichess training catalog with CC0 provenance, player
  and event metadata, ratings, curated phase checkpoints, feature occurrences,
  session-length eligibility, and validation across all 296 source plies.
- Deterministic, UI-independent training engine for White and Black practice,
  later-phase orientation, selected-side sequencing, opponent replay, 3/5/10
  move sessions, pause/resume, safe exit, and per-exercise results.
- Strict canonical SAN assessment with targeted diagnostics for captures,
  pawn-file notation, destination, capitalization, disambiguation, castling,
  promotion, check, and mate.
- Deterministic SAN-feature-aware multiple-choice generation with exactly one
  canonical answer and a safe three-choice fallback.
- Live Board-to-SAN and SAN-to-Board integration in the approved UI, including
  wrong and illegal board-attempt handling, correction without timeline
  advancement, the live one-line move strip, opponent replay, and in-memory
  summaries.
- Shared SAN input buffer and canonical app keypad with castling and promotion
  shortcuts, physical-keyboard availability monitoring on iPhone and iPad,
  manual keypad override, and native Mac focus, Return, Escape, and menu paths.
- Functional UI coverage for live typed correction, multiple-choice and
  SAN-to-Board automatic advancement, pause/resume during the success cue, a
  complete three-move session and summary, touch-only app-keypad enforcement,
  injected external-keyboard visibility and shared-buffer policy, and matching
  Home/About development identities, while retaining the complete
  design-fixture suite.
- A secondary `Replay Move` action for Watch & Write that restores the exact
  pre-move board before replaying the source move, including captured pieces,
  without changing the session timeline or a partially entered SAN answer.
- `Show Answer` for Watch & Write and `Show Move` for Read & Play, with concise
  revealed-answer feedback, explicit Continue pacing, retained prior attempts,
  and the canonical source move applied only where Read & Play requires it.
- Native recovery-action placement across adaptive training layouts plus a Mac
  Practice-menu `Replay Move` command with Command-R.
- Unit and functional UI coverage for replaying a capture, preserving partial
  input, revealing before or after a wrong attempt, honest summary accounting,
  and continuing the real source-game sequence afterward.
