# Licenses, credits and content

**Chess Notation Fluency 2.1 · Copyright © 2026 Mark Harris.**
The project's own code, documentation and icon are under the [MIT License](LICENSE).
Prior grants remain in effect for the revisions to which they apply. Third-party
materials are not relicensed. The [offline MIT text](ChessNotationFluencyApp/Notices/CNF-MIT.txt)
is also the license and copyright notice of all three Swift packages below.

In the app, open **Settings → Acknowledgements → Licenses & Source**.
[Offline texts](ChessNotationFluencyApp/Notices/) accompany the app. See [distribution checks
and component sources](Docs/EngineLicensing.md) before sharing binaries.

## Chess software and artwork

- [SwiftChessTools 1.7.0](https://github.com/Trickfest/SwiftChessTools/tree/v1.7.0)
  supplies ChessCore, ChessUI and ChessUCI under MIT. Preserve the [upstream
  notices](ChessNotationFluencyApp/Notices/CNF-SwiftChessTools.txt), including
  ChessKit (© 2020 Alexander Perechnev), ChessboardKit (© 2025 Oğuzhan Eroğlu),
  Sashite Merida chess pieces under [CC0 1.0](ChessNotationFluencyApp/Notices/CNF-CC0.txt)
  and the other package piece sets. The app uses system fonts.
- [OtterEmbedded 1.0.0](https://github.com/Trickfest/OtterEmbedded/tree/fe922c6404aff1ee8f505866527f2899e0273e56)
  provides the local move predictor. Its resource bundle carries the
  [model and policy notice](https://github.com/Trickfest/OtterEmbedded/blob/fe922c6404aff1ee8f505866527f2899e0273e56/Notices/Otter-LICENSE.txt)
  for Otter by Tarun (Peargent Labs), under MIT.
- [Microsoft ONNX Runtime 1.24.2](https://github.com/microsoft/onnxruntime/tree/v1.24.2)
  uses the C API. Local development normally uses the [Apple artifact](https://github.com/Trickfest/ONNXRuntimeAppleArtifacts/releases/tag/v1.24.2).
  See the [runtime license](ChessNotationFluencyApp/Notices/CNF-ONNXRuntime-MIT.txt),
  [third-party notices](ChessNotationFluencyApp/Notices/CNF-ONNXRuntime-Notices.txt),
  [supplementary component licenses](ChessNotationFluencyApp/Notices/CNF-Runtime-Supplement.txt)
  and [Eigen source information](ChessNotationFluencyApp/Notices/CNF-Eigen-SOURCE.txt).
- [ArasanEmbedded 1.8.1](https://github.com/Trickfest/ArasanEmbedded/tree/e6c8b3d915a3ab51834091adb195449fe6439b74)
  supplies the optional [Arasan engine and network](ChessNotationFluencyApp/Notices/CNF-Arasan.txt)
  and [Fathom reader](ChessNotationFluencyApp/Notices/CNF-Fathom.txt).
- The [endgame selection](BundledContent/README.md#play--record-endgames)
  uses Ronald de Man’s [freely redistributable generated Syzygy data](https://github.com/syzygy1/tb#terms-of-use)
  from the Lichess mirror. The generator does not ship in the app.
  The [opening index](BundledContent/README.md#play--record-openings)
  derives from Lichess’s CC0 chess-openings database, separate from the
  training catalog below.

## Lichess Game Scores

The offline training catalog includes 5,000 standard-chess game scores selected
from the Lichess July 2026 standard rated-game database. Individual source URLs,
stable identifiers, and game numbers are recorded in
`ChessNotationFluencyCore/Resources/TrainingCatalog/catalog.json`; every packed
PGN retains the identical URL in its `Site` tag.

The source archive is
<https://database.lichess.org/standard/lichess_db_standard_rated_2026-07.pgn.zst>.
Lichess database exports are released under the Creative Commons CC0 public
domain dedication: <https://database.lichess.org/>. This data retains its CC0
status; the app's license does not change it. The bundled PGNs preserve the
source Site URL, event, date, result, rating, opening, time control, and
termination tags. Player handles are replaced with `White` and `Black` and
other identifying PGN tags are omitted to keep the in-app display family-friendly.
This is not anonymization: the retained links point to the original public
Lichess games, and older catalog revisions can contain the original handles.
The app identifies bundled games by opening and stable game number instead of
presenting per-game source links. It credits the Lichess open database and CC0
in Settings > Acknowledgements.

The catalog metadata documents why each game was selected and the exact plies
used for notation and phase coverage. `Tools/CatalogCurator` records the
candidate-selection criteria and repeatable workflow. Future curated PGNs must
likewise record their source and redistribution basis; do not add a game merely
because it can be downloaded from a chess site.

## App Branding

Mark Harris owns the [bundled app icon](Design/AppIcon/README.md).
Its inclusion under MIT in 2.0 grants copyright permissions, **not**
trademark rights in the official name or logo, or permission to imply
endorsement. Identify modified builds accurately. For independent apps,
use distinct branding. This does not restrict redistributing the original
work under its license or change the historical 1.x branding terms.

Update the credits, [offline notices](ChessNotationFluencyApp/Notices/)
and [source inventory](Docs/EngineLicensing.md) when dependencies, data
or artwork change.
