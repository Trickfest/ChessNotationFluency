# Chess Notation Fluency

Chess Notation Fluency is an Apple-native training app in development for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Current Status

Phase 3 Steps 4 through 7 are complete. The iPhone, iPad, and Mac design was
approved on August 13, 2026. Phase 4 through Phase 6, Steps 8 through 15, now
provide the first complete in-memory learning loop. The user completed hands-on
review on all three platforms and approved Step 15 on August 16, 2026. Step 16
was implemented, reviewed, and fully validated on August 19, 2026. Step 16 is
complete. Step 17's 48-game offline catalog and live supporting screens were
reviewed and passed the complete cross-platform gate on August 20, 2026. Step
17 is complete. Step 18's schema-versioned Fluency Profile domain, detailed
exercise/session records, reproducible statistics, guarded reset semantics,
and in-memory live integration passed the complete cross-platform gate on
August 20, 2026. The user completed its hands-on review and approved Step 18 on
August 21, 2026. Step 18 is complete. Step 19 now provides one hidden,
app-managed profile, coordinated atomic saving after each completed exercise,
automatic private iCloud placement when available, private device-local fallback
when iCloud is disabled, continuity of the validated active profile when iCloud
is later disabled or signed out, automatic promotion, deterministic
duplicate-profile selection, relaunch recovery, and durable Progress history.
Its complete automated cross-platform gate passed on August 21, 2026. Hands-on
review with signed iPhone, iPad, and Mac builds using the same iCloud account
then confirmed relaunch persistence, sequential cross-device synchronization,
offline iPad practice, reconnection synchronization, and accurate aggregate
counts. The user approved Step 19 on August 21, 2026, so it is complete. Step 20
implements its narrow same-document policy, Reset Statistics, and the remaining
record-derived Home and Progress statistics. Focused Mac and iPhone checks pass;
on August 22, 2026, the user accepted sustained hands-on intended use, waived a
repeat complete cross-platform gate, and marked Step 20 complete. Step 21 is
complete: exactly two complete starter games are
free, while a verified one-time non-consumable unlock exposes the complete
5,000-game anonymized offline catalog. Focused curator, catalog, Mac core,
iPhone entitlement/Library, and Release-resource checks pass. The user completed
hands-on functional review and approved Step 21 on August 23, 2026. Step 22's
integrated copy, metadata, storage, profile-format, acknowledgement, and Mac
Settings polish is also complete: the user reviewed the result, reported no
remaining polish suggestions, and approved it on August 23, 2026. Step 23
personal PGN import is complete and received hands-on approval on August 24,
2026. It accepts pasted text or `.pgn` files, validates complete standard-
position mainlines, stores personal games independently in private iCloud-
backed app storage, and integrates them into Library and Practice.
Step 24 accessibility implementation, focused automation, and hands-on review
are complete and approved as of August 30, 2026. VoiceOver semantics, the
announced correct-answer dwell, Dynamic Type, adaptive appearances,
reduced-motion behavior, hit targets, and keyboard/touch interaction have been
strengthened across the integrated app. Step 25's complete automated gate then
passed on August 31, including the 5,000-game every-move catalog audit, all
representative iPhone/iPad/Mac suites, both Release builds, and direct checks of
the shipped bundles. The user completed and approved the seven-group Step 26
device and workflow review on August 31, then verified the purchase-delivery,
Library-scope, and friendly-piece-reselection fixes found around that review.
Step 26 is complete. Step 27 release preparation is complete as of September
10, 2026, with the source identity locked as `Chess Notation Fluency` version
`1.0 (1)` and the existing bundle and Full Game Library product identifiers retained. App
Store Connect now has one universal app record for iOS/iPadOS and macOS under
Apple ID `6809233054`. The platform signing checkpoint is also complete:
iPhone/iPad retain private iCloud document access, while Mac now adds App
Sandbox and read-only access to user-selected PGN files through a separate
entitlement set. Signed Release builds, embedded-entitlement inspection, a
direct sandboxed Mac file-selection check, and focused imported-game tests pass;
the production `Full Game Library` non-consumable is now saved in App Store
Connect under Apple ID `6810321392` with the current `$4.99` United States price,
all-region availability, English localization, and review information. The
product subsequently advanced to Ready for Review in the unsubmitted iOS draft.
Family
Sharing was enabled after separate confirmation of the irreversible switch and
verified after a full App Store Connect reload. A dedicated two-account United
States Sandbox Test Family is configured with purchase sharing enabled. A
physical iPhone organizer purchase and physical iPad Family Sharing restore
both succeeded, and the family account received all 5,000 games. A Sandbox
revocation exercise continued to return a verified current family-shared
entitlement even after the account was confirmed Not Sharing; the app's
current-entitlement-only reconciliation is in place, and the user accepted the
unpropagated Sandbox result as nonblocking. Signed iOS/iPadOS and Mac Release
archives, local App Store Connect exports, aggregate privacy reports, packaged-
artifact inspection, physical iPhone/iPad installation and practice, and a Mac
archive smoke check all passed. No build was uploaded or submitted at that
historical checkpoint. Step 28 is now in progress: the iOS/iPadOS and macOS
build 1 archives were uploaded and processed as a TestFlight distribution
rehearsal, the external beta was approved, and no public App Review submission
occurred. The user subsequently smoke-tested the app on iPhone, iPad, and Mac
with OS 27 and Xcode 27 without an observed issue. After adopting Xcode 27's
recommended settings, the intended public candidate is now version `1.0 (2)`.
The complete English (U.S.) product-page copy, one preview and six screenshots
per platform, review notes, privacy record, categories, rating, and Full Game
Library review package were saved in App Store Connect on September 19.
Accessibility declarations are recorded as drafts because Apple permits their
publication only after the first release. Draft review submissions are being
assembled, but neither platform has been submitted for public App Review. The
submission checklist is in `Docs/Step28AppStoreCandidateChecklist.md`.

Step 16 renames Home's one-action entry to
`Start Practice`, remembers the current Practice choices, and
adds Mixed beside the two focused modes. Mixed uses SAN-to-Board for the selected
side and Board-to-SAN for the opponent. Length becomes 3, 5, or 10 full-move
rounds, plus Full Game from the initial position. Version 1 does not restore an
unfinished session after process termination or add a Home resume action.

The implemented checkpoint includes a packed 5,000-game training catalog;
deterministic session sequencing; exact canonical SAN assessment;
plausible multiple-choice answers; both Board-to-SAN and SAN-to-Board practice;
White and Black perspectives; phase checkpoints; the SAN keypad and physical
keyboard paths; pause and safe exit; and live session summaries. Watch & Write
also supports replaying the observed move without clearing partial input, while
`Show Answer` and Read & Play's `Show Move` resolve a stuck exercise without
awarding correct-answer credit. Learner-supplied correct answers receive one
brief confirmation and advance automatically; revealed answers retain an
explicit Continue action for inspection.

The current Step 15 review refinement uses a fixed training stage. During
ordinary practice the board and response deck do not move or resize as the
exercise changes state, and the stage does not require vertical scrolling. A
redaction-safe one-line move strip supplies game context without the height of a
vertical scoresheet; it is attached directly below and always matches the
board's width. The response deck uses a square outer surface and matches the
board width when the complete stacked composition fits. On a shorter ordinary
iPhone, it may be slightly wider than the centered board to preserve the
one-screen keypad experience; wider side-by-side layouts keep a compact
independent response column. Automatic source and opponent presentations retain
their brief pacing pause but show only an activity indicator. Touch-only iPhone
and iPad practice uses the app-owned SAN
keypad with its submit action built into the fixed deck. An attached iPhone or
iPad keyboard uses the same software-keyboard-suppressed SAN buffer, including
when it is already attached at launch, while Mac retains its native
keyboard-first path and a concise `Type SAN` hint. The native answer field
stays available when the app keypad is manually shown on
Mac or on iPad with an attached keyboard. Touch and physical-keyboard entry can
be mixed in the same answer. While the keypad is visible, unsupported typing
is ignored and does not submit an attempt; supported characters retain their
exact case, Delete edits the answer, and Return checks it. Hiding the keypad
restores unrestricted native text entry and the existing strict grading.
The composition is chosen from the actual pane geometry so stacked, side-by-side,
short-wide, and dedicated-answer presentations also cover iPad multitasking,
resizable windows, and future foldable-sized iPhone panes.

Step 4's permanent cross-platform route model, screen
ownership, presentation behavior, and Mac command structure were approved on
August 12, 2026, and are specified in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md).

Steps 5 and 6 now form a complete fixture-driven review candidate. Its 35-state
catalog covers launch and profile recovery, the adaptive browsing shell,
practice configuration, both training directions, White and Black perspectives,
keyboard/keypad/multiple-choice inputs, feedback and completion, supporting
destinations, appearance presets, and native Mac commands. The user approved
the initial visual direction on August 12, 2026, and the complete cross-platform
design on August 13, 2026. The approved UI remains the contract for product
behavior. Its fixture mode is preserved alongside ordinary catalog-backed
launches so visual regressions can still be reviewed independently from live
training behavior.

The visual language and exact state catalog are documented in
[`Docs/DesignSystem.md`](Docs/DesignSystem.md). The hands-on review procedure is
in [`Docs/DesignReview.md`](Docs/DesignReview.md).

The repository must remain private throughout development and through the first
App Store release. No license or public reuse grant is offered at this stage.

## Product Boundary

- Native SwiftUI app for iPhone, iPad, and Mac.
- Minimum platforms: iOS/iPadOS 26 and macOS 26, matching the current
  `SwiftChessTools` baseline.
- Sibling dependency: `../SwiftChessTools`, using `ChessCore` and
  `ChessUI`.
- No chess engine dependency. Curated PGN games provide deterministic training
  material.
- App-specific sessions, grading, catalog selection, persistence, and product
  UI stay in this repository.

The app stores the current Practice configuration as each choice changes and
stores the last selected game for predictable Start Practice and
immediate-repeat avoidance.
Steps 18 and 19 record completed exercises and session summaries into one
schema-versioned profile, including exact answer, attempt, timing, feature, and
error facts from which statistics are reconstructed. The profile is saved
atomically after each exercise and session in app-private iCloud storage when
available, or private Application Support storage when iCloud is disabled.
If iCloud becomes definitively unavailable after a cloud profile was active,
the app carries the validated downloaded profile into Application Support and
reconciles it with any existing local copy by history timestamp and UUID. The
app reopens the resulting profile automatically; no user-visible profile file
or location picker is exposed. On launch or a return to the foreground, the app
explicitly asks iCloud for the latest remote representation only when no
practice session or session summary is active. It does not reload the profile
under an active exercise or react to its own local saves. Automatic system
uploads remain unchanged, offline copies remain usable, and unfinished sessions
are not restored.
Current-version iCloud conflict cleanup, Reset Statistics, and the remaining
record-derived Home and Progress statistics are implemented and accepted as
Step 20. Step 21 now implements the shipping catalog and purchase boundary;
Step 23 implements the paid PGN-import feature behind the same Full Game Library
entitlement. Imported games remain separate from statistics, use the private
iCloud/local storage policy, and appear in Library's Imported scope.

## Information Architecture

The approved permanent version 1 structure is documented in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md). It covers
first launch and profile recovery, the browsing shell, focused practice flow,
Settings and storage management, adaptive iPhone/iPad/Mac placement, and native
  Mac menus and shortcuts. It is the baseline implemented by the fixture UI.

## Project Structure

- `ChessNotationFluency`: universal SwiftUI app target.
- `ChessNotationFluencyCore`: UI-independent app-owned framework linked to
  `ChessCore`. It owns the validated catalog, session engine, canonical SAN
  grading, SAN-feature analysis, distractor generation, and input policy.
- `ChessNotationFluencyTests`: unit-test target for the app-owned core.
- `ChessNotationFluencyUITests`: application launch/UI-test target.
- `ChessNotationFluencyApp/AppIcon.icon`: shared Icon Composer document using
  the selected concept artwork to generate the iPhone, iPad, and Mac icons.
- `Scripts/generate-development-build-identity.sh`: creates a timestamped,
  short-token identity inside each Debug app bundle without changing tracked
  source or the App Store version and build numbers.
- `Design/AppIcon`: selected concept source plus prior editable SVG and
  flattened design references retained for future icon iteration.
- `ChessNotationFluencyCore/Resources/TrainingCatalog`: the lightweight
  5,000-game anonymized manifest and packed PGN resource used by live training;
  only a selected game's byte range is decoded on demand.
- `Tools/CatalogCurator`: an offline Swift tool that turns a Lichess CC0
  archive into a deterministic anonymized packed catalog, audit report, and
  coverage report without coupling content additions to session code.
- `Fixtures`: the approved visual-state catalog, kept separate from live
  training behavior.
- `BundledContent` and `TestResources`: content guidance and test-only support.

## Planning Sources

The private workspace root holds the product and implementation plans; they are
intentionally not duplicated into this child repository:

- `/Users/markharris/src/chess-workspace/ChessNotationFluencyNextSteps.md`
- `/Users/markharris/src/chess-workspace/ChessNotationFluencyImplementationPlan.md`

Post-version-1 ideas are kept separate from the frozen release scope in
[`Docs/Post1EnhancementBacklog.md`](Docs/Post1EnhancementBacklog.md). The backlog
records proposals only; none of them is a version 1 release requirement.

## Validation

Run the complete local gate:

```sh
Scripts/validate.sh
```

The Step 19 automated gate passed on August 21, 2026: 138 cases on the primary
iPhone destination (137 passed and one intentional destination-specific skip),
12 compact-iPhone UI checks, nine iPad UI checks, 101 Mac unit tests, and three
optional Mac UI tests. The signed physical-device checkpoint verified the same
private iCloud profile sequentially across iPhone, iPad, and Mac. That checkpoint
passed on August 21, including offline iPad practice followed by successful
reconnection synchronization. The deliberately
disruptive sign-out/reenable and temporary-unavailability paths were accepted
through focused automated coverage rather than forced on the user's devices.

It runs the full iPhone unit/UI suite, targeted compact-iPhone and iPad adaptive
UI checks, Mac unit tests/build, and embedded-framework layout checks. Fixed-
stage UI coverage verifies stable board and response-deck geometry,
the one-line redaction-safe move strip, touch-only keypad availability, and the
actual-pane layout choices without relying on a device model. The UI
suite preserves the 35-state design catalog and also exercises live catalog
selection, canonical correction, automatic correct-answer handoff,
SAN-to-Board attempts, and a complete three-move summary. Functional coverage
also checks compact multiple-choice answer visibility, capture replay,
touch-only keypad enforcement plus injected external-keyboard visibility and
shared-buffer policy, `Show Answer`/`Show Move`, separate `Revealed` summary
accounting, and matching Home/About development identities. The gate verifies
that Xcode generated and declared the shared application icon and a fresh Debug
development identity inside all three platform bundles.

See [`Docs/Validation.md`](Docs/Validation.md) for focused commands and manual
launch checks.
