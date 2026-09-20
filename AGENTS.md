# Chess Notation Fluency Guidance

This file applies to the independent repository at
`/Users/markharris/src/chess-workspace/ChessNotationFluency`. Also read the
parent workspace `AGENTS.md`, `ChessNotationFluencyNextSteps.md`, and
`ChessNotationFluencyImplementationPlan.md`. This child guidance overrides the
workspace guidance when it is more specific.

## Repository Status And Visibility

This is a private product repository. Keep the local repository independent
from the metadata-only parent workspace repo, use `origin` as the canonical
GitHub remote, and keep the GitHub repository private throughout development
and through the first App Store release.

Phase 2, Step 3 established the universal Xcode scaffold. Steps 5 and 6 provide
the complete fixture-driven UI, and the user approved the iPhone,
iPad, and Mac design on August 13, 2026. Step 7 is complete. Phase 4 through
Phase 6, Steps 8 through 15, implement the first catalog-backed functional
learning loop. The user completed hands-on review across iPhone, iPad, and Mac
and approved that checkpoint on August 16, 2026. Step 16 was explicitly
authorized and implemented as a hands-on review candidate on August 19, 2026.
It covers remembered Start Practice, Mixed and focused modes, full-move rounds,
Full Game, and no restoration of unfinished sessions after process termination.
The user completed hands-on review across iPhone, iPad, and Mac, and the full
cross-platform gate passed on August 19, 2026. Step 16 is complete. Step 17's
48-game catalog and live supporting screens received hands-on review, and its
complete cross-platform gate passed on August 20, 2026. Step 17 is complete.
Step 18 was explicitly authorized and implemented on August 20, 2026: the
schema-versioned profile domain, detailed records, reproducible aggregates,
guarded reset semantics, and temporary in-memory live integration are present,
and the complete cross-platform gate passed. The user completed its hands-on
review and approved Step 18 on August 21, 2026. Step 19 now implements one
hidden app-managed profile with coordinated atomic saves, automatic private
iCloud placement, private local fallback, promotion, deterministic protection
against independently created duplicate profiles, relaunch recovery, and
durable Progress history. Its complete automated cross-platform gate passed on
August 21, 2026. Hands-on same-account review then confirmed iPhone-to-iPad-to-
Mac history synchronization, offline iPad practice and later synchronization,
and accurate aggregate counts. The user approved Step 19 on August 21, 2026;
Step 19 is complete. Step 20's deliberately narrow same-document policy, Reset
Statistics, and remaining record-derived Home and Progress surfaces passed
focused Mac and iPhone checks. On August 22, 2026, the user accepted sustained
hands-on intended use, explicitly waived another complete cross-platform gate
after the recent passing Step 19 gate, and marked Step 20 complete. Step 21
replaces the development catalog with exactly two complete starter games and a
5,000-game recent anonymized full library unlocked by a one-time non-consumable
purchase. Its curator, packed catalog, entitlement-aware product paths, and
focused Mac/iPhone checks are implemented. Lichess/CC0 credit is centralized in
Acknowledgements, per-game source links are not exposed, and Import PGN requires
the full-library entitlement. The user completed hands-on functional review and
approved Step 21 on August 23, 2026. No repeat complete cross-platform gate was
requested. Step 22 then polished the integrated Home, Game Info, Settings,
Acknowledgements, profile-format boundary, and Mac single-window Settings
experience. The user completed hands-on review, reported no remaining polish
suggestions, and approved Step 22 on August 23, 2026. Step 23 is implemented
with paid pasted/file PGN import, semantic replay validation, private
iCloud/local persistence, duplicate handling, phase derivation, practice
integration, deletion, and an Imported Library scope. Focused core tests and
Mac/iPhone/iPad builds pass; the user completed hands-on review and approved
Step 23 on August 24, 2026. Step 24 accessibility implementation and focused
iPhone, iPad, and Mac validation are complete. Hands-on VoiceOver review is
approved across all three platforms. Hands-on Light and Dark Mode, Increase
Contrast, Reduce Transparency, iPhone/iPad large-text, Reduce Motion, and
iPhone/iPad touch-target and orientation review are also approved. Full
Keyboard Access passed on Mac. On the current physical iPad, Full Keyboard
Access can traverse the app but skips the fixed training response bar. The
unverified response-bar experiment is preserved at
`branch/ipad-full-keyboard-access-tab-order-experiment-2026-08-30` commit
`6f51fec`; `main` retains the proven SAN-input implementation. On August 30,
the user physically verified iPad hardware-keyboard SAN entry and Return,
keypad toggling with buffer preservation, touch-only keypad entry, and the
equivalent Mac keyboard/keypad flow after the rollback. The iPad Tab limitation
remains an accepted deferral. Pointer/hover behavior then passed hands-on iPad
and Mac review, and the user approved Step 24 as complete on August 30, 2026.
Step 25's complete automated gate passed on August 31, 2026. Its evidence
accounts for 176 primary-iPhone cases, 12 compact-iPhone UI cases, nine iPad UI
cases, 126 unique Mac unit cases including the all-5,000-game every-move audit,
and three representative Mac UI cases. Both Release products built, and their
catalog resources, embedded frameworks, runpaths, StoreKit-fixture exclusion,
and Debug-fixture exclusion passed direct artifact inspection. The user then
approved all seven Step 26 device and workflow groups on August 31, 2026 and
verified the follow-up purchase-delivery, Library-scope, and friendly-piece-
reselection fixes. Step 26 is complete. Step 27 release preparation completed
on September 10, 2026: the source release identity is locked as
`Chess Notation Fluency` version `1.0 (1)`, with the existing bundle and
non-consumable identifiers. The `$1.99` price recorded at the Step 27 checkpoint
was revised to `$4.99` on September 13, 2026. A single App Store Connect record now
contains the iOS/iPadOS and macOS platforms under Apple ID `6809233054`, with
the exact release name and shared bundle identifier accepted. Production
purchase configuration is complete: the
non-consumable is saved under Apple ID `6810321392`, costs `$4.99` in the United
States, is available in all current and future regions, and has its English
localization and review information. It subsequently advanced to Ready for
Review in the unsubmitted iOS draft. After explicit confirmation of the
irreversible action, Family Sharing was enabled and verified after a full App
Store Connect reload. A dedicated two-account United States Sandbox Test Family
is configured
with purchase sharing enabled. On September 10, hands-on physical-device
validation confirmed the organizer purchase on iPhone and Family Sharing
restore on iPad, including access to all 5,000 games. A physical-iPad
revocation exercise confirmed the family account was Not Sharing, but Apple
Sandbox continued to return a verified current family-shared entitlement with
no revocation. The app now uses StoreKit current entitlements as its sole
steady-state authority, and the user accepted the unpropagated Sandbox result
as nonblocking. The platform signing and
entitlement checkpoint is complete: iPhone/iPad retain private iCloud document
access, Mac uses the same private container with App Sandbox and read-only
user-selected PGN access, and signed Release builds, embedded-entitlement
inspection, direct sandboxed Mac PGN selection, and focused imported-game tests
pass. The approved Azure-hosted Privacy and Support pages are live, the app
links to both, and App Store Connect now has the matching platform Support URLs,
shared Privacy Policy URL, and a published `Data Not Collected` response.
Signed iOS/iPadOS and Mac Release archives, local App Store Connect exports,
aggregate privacy reports, packaged-artifact inspection, physical iPhone/iPad
installation and practice, and a Mac archive smoke check passed. No build had
been uploaded when Step 27 closed. Step 28 is now in progress: the iOS/iPadOS
and macOS build 1 archives were uploaded and processed as a TestFlight
distribution rehearsal, the external beta was approved, and no public App
Review submission occurred. The user then smoke-tested the app on OS 27 across
iPhone, iPad, and Mac with Xcode 27. After accepting Xcode 27's recommended
project settings, version `1.0 (2)` is the intended final candidate. Track the
remaining gate in `Docs/Step28AppStoreCandidateChecklist.md`. Its complete
automated platform gate, signed iOS/iPadOS and Mac archives, direct packaged-
artifact inspection, and local App Store Connect exports passed on September
17, 2026. On September 18, both signed build 2 archives were uploaded to App
Store Connect, completed server-side processing, and had their export-
compliance answers recorded as using none of the listed encryption algorithms.
Both platform builds were added to the internal `Owner Preflight` group and
installed through TestFlight on iPhone, iPad, and Mac. The user completed the
exact-candidate regression on September 18, including representative practice,
Library and purchase delivery, PGN import, iCloud synchronization, supporting
screens, Light Mode, and VoiceOver, and accepted `1.0 (2)` as the final binary
candidate. The complete English (U.S.) product-page copy, one preview and six
screenshots per platform, review notes, privacy record, categories, rating, and
Full Game Library review package were then saved in App Store Connect on
September 19.
Accessibility declarations are recorded as drafts because Apple permits
publication only after the first release. Draft review submissions are being
assembled, but neither platform has been submitted for public App Review.

## Approved Design Contract

Preserve the approved information architecture, platform adaptation, and visual
language while replacing fixture behavior with tested product behavior. The
Step 15 checkpoint includes:

- training-session sequencing or scoring
- SAN grading or plausible answer generation
- PGN catalog loading and phase selection
- Board-to-SAN and SAN-to-Board integration
- app-keypad and physical-keyboard input

The approved design fixtures remain available as an explicit debug mode while
ordinary launches use live catalog-backed behavior. Step 19 owns durable profile
placement. Step 20 implements current-version iCloud conflict cleanup, Reset
Statistics, and the remaining history-backed supporting statistics without
custom version ranking or record merging. Step 21 is the approved purchase and
catalog milestone: two starter games remain fully functional, while StoreKit 2
governs a one-time `Full Game Library` unlock for the anonymized full catalog.
Material changes to the approved layout or interaction model require renewed
user review.

For the version 1 release, configure the free app and `Full Game Library`
non-consumable as one universal purchase across iPhone, iPad, and Mac. Enable
Family Sharing for the non-consumable in App Store Connect so an eligible
purchase can be shared with up to five additional family members. The Family
Sharing switch is irreversible: turn it on during Step 27, expose related copy
only when StoreKit reports `isFamilyShareable`, and validate entitlement gain,
restore, and revocation with a Sandbox Test Family.

## Architecture Boundary

- Use native Swift and SwiftUI for the product experience.
- Consume `ChessCore` and `ChessUI` from sibling `../SwiftChessTools`.
- Keep app-specific presentation, session, grading, catalog, storage, and
  product behavior here.
- Move code into `SwiftChessTools` only when it is genuinely reusable across
  chess applications. Follow that repo's `AGENTS.md` and documentation/testing
  requirements when doing so.
- Do not add Stockfish, Arasan, or another chess engine. Version 1 is an
  offline, curated-PGN training tool.
- Before the first public release, do not add compatibility migrations for
  development-only profile formats or behavior unless the user explicitly
  requests one. Reinstalling or resetting development data is acceptable; add
  durable migration policy when released builds make it necessary.
- Preserve the sibling dependency during local development unless the user
  explicitly requests a remote package dependency.

## Validation

Normally run `Scripts/validate.sh` after UI, test, or project-configuration changes. It
executes the full iPhone unit/UI suite, compact-iPhone and representative iPad
UI/layout checks, Mac unit tests/build, and runtime framework-layout checks.
Follow `Docs/Validation.md` for direct-launch review commands. Local validation
is required; GitHub-hosted workflows are optional diagnostics and must not
become a release gate.

The all-5,000-game distractor audit is deliberately exhaustive, expensive, and
platform independent. Run it exactly once in the macOS unit stage of the full
gate; its iOS invocation is an intentional skip. Keep the focused SAN edge-case
and representative catalog checks on every platform. Do not duplicate the
exhaustive audit across Apple destinations. It remains required after shipping-
catalog, canonical-SAN, or distractor-generator changes and before release.
For future gates, ask the user to run this one audit in iTerm, inspect its
`.xcresult`, and only after confirming a same-revision pass resume the remaining
gate with `SKIP_EXHAUSTIVE_MAC_AUDIT=1`. Do not start the expensive audit through
the assistant unless the user requests a different workflow.

The completed Step 18 gate ran 126 cases on the primary iPhone destination
(125 passed and one intentional destination-specific skip), 12 compact-iPhone
UI checks, nine iPad UI checks, 90 Mac unit tests, and three optional Mac UI
tests. Keep those exact counts and the current result-bundle paths in
`Docs/Validation.md`.

Keep generated products, DerivedData, SwiftPM caches, signing material, and
Xcode user state untracked. Update product and validation documentation when
the project structure or required checks change.
