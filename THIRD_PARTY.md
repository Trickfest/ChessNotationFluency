# Licenses, credits and content

**Chess Notation Fluency 2.0 · Copyright © 2026 Mark Harris.**
The project's own 2.0 code, documentation and bundled icon artwork may be
redistributed and modified under the [GNU Affero General Public License
version 3 only](LICENSE) (`AGPL-3.0-only`). This program comes without
warranty to the extent permitted by law. The December 12, 2026 changes
add Play & Record and combine the libraries below. Both packaged model files
are unchanged. The [native build recipe](Scripts/SourceKit/README.md) adapts
the app and Maia package references for local builds, and adjusts runtime
dependency paths, archive contents and build settings in a working copy.
It does not replace the upstream licenses. Prior MIT grants for 1.x code and
documentation remain in effect. The [original MIT notice](ChessNotationFluencyApp/Notices/CNF-MIT.txt)
also matches the SwiftChessTools license.

In the app, open **Settings → Acknowledgements → Licenses & Source**.
[Offline texts](ChessNotationFluencyApp/Notices/) accompany the app. Each
third-party contribution retains its own license. See [distribution checks
and corresponding source](Docs/EngineLicensing.md) before sharing binaries.

## Chess software and artwork

- [SwiftChessTools 1.5.0](https://github.com/Trickfest/SwiftChessTools/tree/v1.5.0)
  supplies ChessCore, ChessUI and ChessUCI under MIT. Preserve the [upstream
  notices](ChessNotationFluencyApp/Notices/CNF-SwiftChessTools.txt), including
  ChessKit (© 2020 Alexander Perechnev), ChessboardKit (© 2025 Oğuzhan Eroğlu),
  Sashite Merida chess pieces under [CC0 1.0](ChessNotationFluencyApp/Notices/CNF-CC0.txt)
  and the other package piece sets. The app uses system fonts.
- [MaiaEmbedded 2.2.0](https://github.com/Trickfest/MaiaEmbedded/tree/v2.2.0)
  (`AGPL-3.0-only`) adapts encoding, orientation, move mappings and history
  from [Maia-3](https://github.com/CSSLab/maia3/tree/1e13597c42d4858b7cfd7cfdae01e297263364b2)
  (© University of Toronto CSSLab contributors). The [79M checkpoint](https://huggingface.co/UofTCSSLab/Maia3-79M/tree/a107d6ceb7b298cb04ae1da4edffe2939858b894)
  and [Mobile Maia ONNX conversion](https://github.com/Dash1971/maia-chess-android/blob/5f6743eed5491d2e8413fe0dfd1f8ef612d0aa84/MODEL_PROVENANCE.md)
  retain the [AGPLv3](ChessNotationFluencyApp/Notices/CNF-AGPL-3.0.txt).
  Credit to Dash (© 2026, Mobile Maia exporter); no Android app code is linked.
- [Microsoft ONNX Runtime 1.24.2](https://github.com/microsoft/onnxruntime/tree/v1.24.2)
  and the [Objective-C bindings](https://github.com/microsoft/onnxruntime-swift-package-manager/tree/b7fb7f7dea8a2469e6335d95a61b8f36d0dc83b2)
  are MIT licensed. Preserve both the [runtime license](ChessNotationFluencyApp/Notices/CNF-ONNXRuntime-MIT.txt)
  and [binding license](ChessNotationFluencyApp/Notices/CNF-ONNXBindings-MIT.txt),
  plus [Microsoft's third-party notices](ChessNotationFluencyApp/Notices/CNF-ONNXRuntime-Notices.txt)
  from the [reference archive](https://github.com/Trickfest/ONNXRuntimeAppleArtifacts/releases/tag/v1.24.2).
  For the source-built runtime, keep the [additional sources and
  notices](Scripts/SourceKit/README.md#source-and-notice-map) as well.
  Eigen's MPL 2.0 sources are in `downloads/eigen-alt.zip` in the matching
  source kit. The runtime license does not cover the model.
- [StockfishEmbedded 1.17.1](https://github.com/Trickfest/StockfishEmbedded/tree/v1.17.1)
  links [Stockfish](https://github.com/official-stockfish/Stockfish/tree/feb944e2d7a5549e46a7fa741422e2729b4be706)
  (© 2004–2026 [the Stockfish developers](ChessNotationFluencyApp/Notices/CNF-Stockfish-Authors.txt);
  derived from Glaurung 2.1) for optional evaluation. The wrapper is
  [GPLv3](ChessNotationFluencyApp/Notices/CNF-GPL-3.0.txt); upstream
  v3-or-later grants are used at v3. The [NNUE](https://github.com/official-stockfish/networks/blob/master/nn-6abd563d6cfa.nnue)
  comes from the [CC0 network collection](https://github.com/official-stockfish/networks/blob/master/README.md).
  Stockfish credits [Leela Chess Zero training data](https://storage.lczero.org/files/training_data)
  under [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The
  training database itself is not bundled. The vendored source also credits
  Dale Weiler for [incbin.h](https://github.com/official-stockfish/Stockfish/blob/feb944e2d7a5549e46a7fa741422e2729b4be706/src/incbin/UNLICENCE)
  (public domain). SFEngine builds with embedded networks disabled.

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
Its inclusion under AGPLv3 in 2.0 grants copyright permissions, **not**
trademark rights in the official name or logo, or permission to imply
endorsement. Identify modified builds accurately. For independent apps,
use distinct branding. This does not restrict redistributing the original
work under its license or change the historical 1.x branding terms.

Update the credits, [offline notices](ChessNotationFluencyApp/Notices/)
and [source inventory](Docs/EngineLicensing.md) when dependencies, data
or artwork change.
