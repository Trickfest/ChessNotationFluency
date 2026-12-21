# Chess Notation Fluency

Learn to read and write chess moves on iPhone, iPad, and Mac. Practice
Standard Algebraic Notation (SAN) with 5,000 real games, play against Otter
on your own chessboard, or record a game with a friend. The catalog and
both chess engines work offline. No account or purchase is required.

[App Store](https://apps.apple.com/app/id6809233054) · [Website and support](https://www.marktharris.com/apps/chess-notation-fluency/) · [Build from Git](#quick-start) · [Distribution builds](#building-for-distribution)

| Practice notation | Play against Otter | Record a game |
| :---: | :---: | :---: |
| <img src="Docs/Images/practice.png" width="280" alt="Enter the highlighted move using the SAN keypad"> | <img src="Docs/Images/play.png" width="280" alt="Follow the opening, Otter’s reply and an optional Arasan evaluation"> | <img src="Docs/Images/record.png" width="280" alt="Record both sides using the board below the move list"> |

This source tree targets version 2.2. The App Store version
may differ. See the [changelog](CHANGELOG.md) for details.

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
Play against Otter with a physical board (or visualize the position).
Choose White, Black, or Random. Select one of eleven strength bands, from
below 1100 to 2000+ (default 1600–1699). By default Otter
assumes you’re evenly matched. Open
**Advanced Options** to enter your own rating or change the variety of replies.
Enter your SAN and play the reply on your board. Optional speech reads it
aloud. **Verify Position** shows the board when needed. Optional Arasan
evaluation reports a score, never a suggested move. Choose Off (default),
Live or On Demand. Covered endings can show a tablebase win or draw.

Choose **Record a Game** for two human players. Alternate between SAN and
on-screen board entry, undo or redo a move, or [edit the scoresheet](#editing-a-recording).
The recorder does not run either engine. Both modes are untimed. Relaxed
notation lets you omit a final `+` or `#`; Strict requires exact SAN.
Neither changes practice grading or contributes to Progress. **Flip Board**
in the recorder or **Verify Position** keeps your chosen view for that game.

Both modes identify openings offline by position. Verify Position shows the
full variation for the move you’re reviewing. PGN exports include the last
recognized name and ECO code.

One game is kept locally. **Pause** offers Resume Game, Save & Exit,
New Game and Abandon Game. A new setup doesn’t replace your saved game
until you confirm. Export a finished game as PGN or explicitly save a copy
to Library to keep it. Only the Library copy can sync.

New games remember the last mode and accepted settings on this device,
including spoken replies. Recording and Otter keep separate notation choices.
Random draws a fresh side at each start. Resuming uses the saved game's
own settings.
The [separate test host](Docs/PlayAndRecord.md) exercises shared logic with
its own bundle ID and no access to your training profile.

### Editing a recording

Tap a move to see the board **after** it. From 20 numbered rows onward,
**Go to Move** scrolls to a row so you can choose White or Black. To fix
a mistake, choose **Correct**. The board steps back one half-move. Enter
the replacement on the board or in notation. Both show the same preview.

**Review Changes** replays the following moves. If a move can’t be played,
choose **Fix** to replace it, **Revisit** to change an earlier edit, or
**Undo Edit** to reverse the last draft change. Later moves wait in order.
Use **More** to insert a move, delete one, or deliberately **Replace From
Here** and drop the continuation. A missing turn stays in its own column.

Check the result and any lost marks or redo moves before **Save Changes**.
You can keep an agreed draw or reopen the game. A forced ending determines
the result. Cancel and discard to leave the saved line alone. Closing the
app before saving can also discard a draft.

Choose **Annotate** to add, change or remove a mark. Outside a draft this
saves immediately. **Undo annotation** restores the previous mark without
taking back a move. A finished recording offers **Copy PGN**, **Export PGN**
and **Save to Library**. The PGN includes the marks. Earlier copies stay
as they were.

## Quick Start

Target iOS/iPadOS 26+ or macOS 26+ on Apple silicon. Use Xcode 27.3.
Clone into a new directory with the following repositories side by side.
The engines bring their own models. Prepare the endgame files once before
opening Xcode. Both models, the opening index and the endgames are included
in the installed app, with no player downloads.

```sh
git clone --branch main --single-branch https://github.com/Trickfest/ChessNotationFluency.git
git clone --branch v1.8.0 --single-branch https://github.com/Trickfest/SwiftChessTools.git
cd ChessNotationFluency
bash Scripts/prepare-syzygy.sh
```

Open [ChessNotationFluency.xcworkspace](ChessNotationFluency.xcworkspace)
and select the **ChessNotationFluency** scheme. Use the workspace, not
one of the standalone projects. The workspace
includes `../SwiftChessTools` so the app, the isolated **PlayAndRecord**
test host and Otter use one local copy of the chess rules. SwiftPM pulls
OtterEmbedded 1.0.0, ArasanEmbedded 1.8.1 and the checksum-pinned ONNX
Runtime dependency. See [model delivery](Docs/PlayAndRecordArchitecture.md#model-delivery)
and [offline data](BundledContent/README.md). Use a separate SwiftChessTools
checkout if needed rather than switching an existing working copy.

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

## Building for distribution

For everyday development, use the workspace above. For an engine-linked
candidate, use the [source-built runtime](Docs/AppleRuntime.md) instead:
the developer binary is not the distribution configuration. Check the
[licenses and packaging](Docs/EngineLicensing.md) before sharing a build.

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
- `Tools/OpeningIndex`: builds the checked-in Lichess position index from
  pinned opening lines; not part of the training catalog.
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
- [Play & Record architecture](Docs/PlayAndRecordArchitecture.md)
- [Engine licensing decision and distribution checks](Docs/EngineLicensing.md)
- [Building and inspecting the Apple runtime](Docs/AppleRuntime.md)
- [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md) and [private security reporting](SECURITY.md)

## License

CNF’s own code, documentation and app icon are [MIT licensed](LICENSE).
Third-party materials retain their original terms. See [component notices and asset
use](THIRD_PARTY.md). [Distribution checks](Docs/EngineLicensing.md)
are separate from the ability to build and run locally.
