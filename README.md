# Chess Notation Fluency

Learn to read and write chess moves on iPhone, iPad, and Mac. Practice
Standard Algebraic Notation (SAN) with 5,000 real games, play against Maia-3
on your own chessboard, or record a game with a friend. The catalog and
both chess engines work offline. No account or purchase is required.

[App Store](https://apps.apple.com/app/id6809233054) · [Website and support](https://www.marktharris.com/apps/chess-notation-fluency/) · [Build from Git](#quick-start) · [Source packages](#source-packages)

| Practice notation | Play against Maia | Record a game |
| :---: | :---: | :---: |
| ![Enter the highlighted move using the SAN keypad](Docs/Images/practice.png) | ![Follow the scoresheet, Maia’s reply and an optional evaluation](Docs/Images/play.png) | ![Record both sides on the board beside the move list](Docs/Images/record.png) |

`main` contains the 2.0 source. `branch/cnf-1.x` preserves the engine-free
line. See the [changelog](CHANGELOG.md) for source changes; the store
version may differ.

## Practice and Library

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

## Play & Record

Choose **Play & Record** on Home.
Play against Maia-3 with a physical board (or visualize the position).
Choose White, Black, or Random and set Maia’s rating. By default Maia
assumes you’re evenly matched. Open
**Advanced Options** to enter your own rating or change the variety of replies.
Enter your SAN and play the reply on your board. Optional speech reads it
aloud. **Verify Position** shows the board when needed. Optional Stockfish
evaluation reports a score, never a suggested move.

Choose **Record a Game** for two human players. Alternate between SAN and
on-screen board entry, undo or redo a move, or correct an earlier position.
The recorder does not run either engine. Both modes are untimed. Relaxed
notation lets you omit a final `+` or `#`; Strict requires exact SAN.
Neither changes practice grading or contributes to Progress.

One game is kept locally. Before replacing it, export a finished game as
PGN or explicitly save a copy to Library. Only the Library copy can sync.
The [separate test host](Docs/PlayAndRecord.md) exercises shared logic with
its own bundle ID and no access to your training profile.

## Quick Start

Target iOS/iPadOS 26+ or macOS 26+ on Apple silicon. Use Xcode 27.2.
Clone into a new directory with the following repositories side by side.
This is the development setup. Provision both models **before building**.
They ship in the app and are usable offline from first launch.

```sh
git clone --branch main --single-branch https://github.com/Trickfest/ChessNotationFluency.git
git clone --branch v1.5.0 --single-branch https://github.com/Trickfest/SwiftChessTools.git
git clone --branch v1.17.1 --single-branch https://github.com/Trickfest/StockfishEmbedded.git
git clone --branch v2.2.0 --single-branch https://github.com/Trickfest/MaiaEmbedded.git
MaiaEmbedded/Scripts/download-model.sh
StockfishEmbedded/Scripts/download-nnue.sh
cd ChessNotationFluency
```

Open [ChessNotationFluency.xcworkspace](ChessNotationFluency.xcworkspace)
and select the **ChessNotationFluency** scheme. Use the workspace, not
one of the standalone projects. The workspace
includes `../SwiftChessTools` so the app, the isolated **PlayAndRecord**
test host and Maia use one local copy of the chess rules.
StockfishEmbedded is also a local package. The MaiaEmbedded
checkout supplies model bytes, **not** a second code dependency. Xcode
resolves MaiaEmbedded 2.2.0 and the ONNX Runtime binary via SwiftPM. See
[exact inputs](Docs/EngineLicensing.md#exact-inputs-for-the-local-20-build).
SwiftPM does not pin the local sibling directories. If you already develop
these packages, use separate checkouts for the versions above instead of
switching your working copies.

Use an iPhone simulator that has no Apple Account signed in. Boot it in
Simulator, then run `xcrun simctl list devices booted` to find its UDID. Set
`cnf_simulator_id` below to that UDID.

```sh
cnf_simulator_id='<booted iPhone simulator UDID>'
xcodebuild -workspace ChessNotationFluency.xcworkspace -scheme ChessNotationFluency \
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
xcodebuild -workspace ChessNotationFluency.xcworkspace -scheme ChessNotationFluency \
  -configuration Debug -destination "platform=iOS Simulator,id=$cnf_simulator_id" \
  -derivedDataPath .build/quick-start CODE_SIGNING_ALLOWED=NO \
  -only-testing:ChessNotationFluencyTests/SANInputStateTests test
```

See the [validation guide](Docs/Validation.md) for UI tests, accessibility
checks, and the full local gate (`Scripts/validate.sh`).

## Source packages

For a particular binary, use **Settings → Acknowledgements → Licenses & Source**
to identify its [matching release](https://github.com/Trickfest/ChessNotationFluency/releases).
Choose the attached `…-source.tar.gz` and its `.sha256` file, not GitHub’s
automatic ZIP. Verify the checksum, extract the archive, and follow its
top-level README. That kit includes the model weights, exporter, native
runtime sources and build tools missing from a Git checkout. Install the
listed prerequisites before building offline. See the [rebuild guide](Scripts/SourceKit/README.md)
and [how the kit is assembled](Docs/SourceInputs.md).

## Project Structure

- `ChessNotationFluencyApp`: universal SwiftUI app. Screen files are named for
  their feature; `FluencyAppModel.swift` coordinates navigation and practice.
- `ChessNotationFluencyApp/PlayAndRecord`: the product screens, keyboard and
  PGN file export. `PlayAndRecord/Core`, `PlayAndRecord/Engines` and
  `PlayAndRecord/PlayController.swift` are shared by the app and the isolated
  host. `PlayAndRecord/UI` and its measurement tools are host-only.
- `PlayAndRecordTests`: isolated rules, storage, engine and lifecycle checks.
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
- [Future enhancements](Docs/Post1EnhancementBacklog.md)
- [2.0 Play & Record architecture](Docs/PlayAndRecordArchitecture.md)
- [2.0 engine licensing decision and distribution checks](Docs/EngineLicensing.md)
- [Source packaging and native rebuild](Docs/SourceInputs.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md) and [private security reporting](SECURITY.md)

## License

CNF 2.0 is licensed under the [GNU AGPL version 3 only](LICENSE).
Earlier MIT grants remain in effect. See [component notices and asset
use](THIRD_PARTY.md). [Distribution checks](Docs/EngineLicensing.md)
are separate from the ability to build and run locally.
