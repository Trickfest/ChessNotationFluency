# Chess Notation Fluency

Chess Notation Fluency is a SwiftUI app for practicing Standard Algebraic
Notation (SAN) on iPhone, iPad, and Mac. Watch a move and write its notation,
or read the notation and play the move on the board.

## Capabilities

- Watch & Write (Board to SAN) and Read & Play (SAN to Board), with Mixed
  practice, phase selection, short rounds, and Full Game sessions.
- Canonical SAN grading, plausible multiple-choice answers, a native SAN
  keypad, and physical-keyboard input sharing one answer buffer.
- All 5,000 bundled games and personal PGN import included, with no
  purchases, subscriptions, ads, or app account required.
- Private durable exercise/session history, record-derived Progress statistics,
  automatic iCloud placement when available, and a device-local fallback.
- Adaptive iPhone, iPad, and Mac layouts, native Mac menus, accessibility
  support, and saved appearance/board-coordinate preferences.

Player handles are omitted from the bundled games to keep the app
family-friendly. Original Lichess game links remain in the source catalog.

## Private Play & Record prototype

On `branch/cnf-2.0`, open **PlayAndRecord.xcodeproj**, not the training
project, for the isolated [prototype and device checklist](Docs/PlayAndRecord.md).
It uses a different bundle ID, separate local storage and two bundled models.
It does not modify the training app or synchronize with its Library. The
quick start below remains for the engine-free 1.x project.

## Quick Start

The app targets iOS/iPadOS 26 and macOS 26 or later. The simulator quick start
below uses Xcode 27.1. Clone the app and SwiftChessTools into the same parent
directory; the project links `ChessCore` and `ChessUI` from the sibling package
and does not need a chess engine.

```sh
git clone https://github.com/Trickfest/ChessNotationFluency.git
git clone --branch v1.4.0 --single-branch https://github.com/Trickfest/SwiftChessTools.git
git -C SwiftChessTools rev-parse HEAD
cd ChessNotationFluency
```

The expected SwiftChessTools commit is `7dae023a7a171209134832e28d300b164aac47d9`.
Use an iPhone simulator that has no Apple Account signed in. Boot it in
Simulator, then run `xcrun simctl list devices booted` to find its UDID. Set
`cnf_simulator_id` below to that UDID.

```sh
cnf_simulator_id='<booted iPhone simulator UDID>'
xcodebuild -project ChessNotationFluency.xcodeproj -scheme ChessNotationFluency \
  -configuration Debug -destination "platform=iOS Simulator,id=$cnf_simulator_id" \
  -derivedDataPath .build/quick-start CODE_SIGNING_ALLOWED=NO build
xcrun simctl install "$cnf_simulator_id" \
  .build/quick-start/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app
xcrun simctl launch "$cnf_simulator_id" com.trickfest.ChessNotationFluency
```

This runs the normal app with simulator-local storage; no signing team or
production iCloud access is required. For signed forks, use your own bundle
identifier and signing configuration. Use your own container if enabling
iCloud; the app and entitlements must refer to the same container.

For a focused practice-input check on the same simulator:

```sh
xcodebuild -project ChessNotationFluency.xcodeproj -scheme ChessNotationFluency \
  -configuration Debug -destination "platform=iOS Simulator,id=$cnf_simulator_id" \
  -derivedDataPath .build/quick-start CODE_SIGNING_ALLOWED=NO \
  -only-testing:ChessNotationFluencyTests/SANInputStateTests test
```

See the [validation guide](Docs/Validation.md) for UI tests, accessibility
checks, and the full local gate (`Scripts/validate.sh`).

## Project Structure

- `ChessNotationFluencyApp`: universal SwiftUI app. Screen files are named for
  their feature; `FluencyAppModel.swift` coordinates navigation and practice.
- `ChessNotationFluencyCore`: UI-independent app-owned framework linked to
  `ChessCore`. It owns the validated catalog, session engine, canonical SAN
  grading, SAN-feature analysis, distractor generation, and input policy.
  Catalog resources, selection, and validation each have their own file, as
  do profile records and practice statistics.
- `ChessNotationFluencyTests`: unit-test target for the app-owned core.
- `ChessNotationFluencyUITests`: application launch/UI-test target.
- `ChessNotationFluencyApp/AppIcon.icon`: shared Icon Composer document using
  the selected concept artwork to generate the iPhone, iPad, and Mac icons.
- `Scripts/generate-development-build-identity.sh`: creates a timestamped,
  short-token identity inside each Debug app bundle without changing tracked
  source or the App Store version and build numbers.
- `Design/AppIcon`: selected concept source plus prior editable SVG and
  flattened design references retained for future icon iteration.
- `ChessNotationFluencyCore/Resources/TrainingCatalog`: the 5,000-game manifest
  and packed PGN used by live training. Only the selected game's byte range is
  decoded on demand.
- `Tools/CatalogCurator`: an offline Swift tool that turns a Lichess CC0
  archive into the packed catalog and audit and coverage reports.
- `Fixtures`: the approved visual-state catalog, kept separate from live
  training behavior.
- `BundledContent` and `TestResources`: content guidance and test-only support.

## Documentation

- [Information architecture](Docs/InformationArchitecture.md)
- [Design system](Docs/DesignSystem.md)
- [Validation](Docs/Validation.md)
- [Privacy and data handling](Docs/Privacy.md)
- [Catalog curation tool](Tools/CatalogCurator/README.md)
- [2.0 requirements and future enhancements](Docs/Post1EnhancementBacklog.md)
- [2.0 Play & Record architecture](Docs/PlayAndRecordArchitecture.md)
- [2.0 engine licensing decision and distribution checks](Docs/EngineLicensing.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md) and [private security reporting](SECURITY.md)

## License

Project-owned code and documentation in 1.x are [MIT licensed](LICENSE).
For catalog data, upstream notices, and official app branding, see
[Third-party notices and asset use](THIRD_PARTY.md).

The [plan for 2.0](Docs/EngineLicensing.md#decision) is to license the
engine-enabled app under AGPLv3. This does not change the license of 1.x.
