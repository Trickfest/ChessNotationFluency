# Chess Notation Fluency

Chess Notation Fluency is an Apple-native training app for becoming
comfortable reading and producing canonical Standard Algebraic Notation (SAN)
through realistic game sequences. It is intended for short, focused practice
sessions rather than coordinate flash cards or heavy gamification.

## Capabilities

- Watch & Write (Board to SAN) and Read & Play (SAN to Board), with Mixed
  practice, phase selection, short rounds, and Full Game sessions.
- Canonical SAN grading, plausible multiple-choice answers, a native SAN
  keypad, and physical-keyboard input sharing one answer buffer.
- Two free starter games and a one-time Full Game Library unlock for the
  anonymized 5,000-game catalog and personal PGN import.
- Private durable exercise/session history, record-derived Progress statistics,
  automatic iCloud placement when available, and a device-local fallback.
- Adaptive iPhone, iPad, and Mac layouts, native Mac menus, accessibility
  support, and saved appearance/board-coordinate preferences.

The repository stays private. Local version/build settings do not establish
App Store submission or availability; verify live store state separately.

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
Completed exercises and session summaries are stored in one schema-versioned
profile, including exact answer, attempt, timing, feature, and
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
Current-version iCloud conflict cleanup and Reset Statistics are supported.
Personal PGN import uses the same Full Game Library entitlement. Imported games
remain separate from statistics, use the private iCloud/local storage policy, and appear in Library's Imported scope.

## Information Architecture

The approved permanent version 1 structure is documented in
[`Docs/InformationArchitecture.md`](Docs/InformationArchitecture.md). It covers
first launch and profile recovery, the browsing shell, focused practice flow,
Settings and storage management, adaptive iPhone/iPad/Mac placement, and native
Mac menus and shortcuts. Debug fixtures provide repeatable design review.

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

## Documentation

- [Information architecture](Docs/InformationArchitecture.md)
- [Design system](Docs/DesignSystem.md)
- [Validation](Docs/Validation.md)
- [Privacy and data handling](Docs/Privacy.md)
- [Future enhancements](Docs/Post1EnhancementBacklog.md)
- [App Store product copy](Docs/AppStoreProductPageCopy.md) and
  [media workspace](Docs/AppStoreMediaWorkspace.md)

Future enhancements are proposals, not release commitments. Completed changes
belong in [CHANGELOG.md](CHANGELOG.md) and Git history.

## Validation

Run the complete local gate:

```sh
Scripts/validate.sh
```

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
