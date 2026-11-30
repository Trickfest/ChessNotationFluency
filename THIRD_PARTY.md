# Third-Party Software And Content

The app depends on the sibling `../SwiftChessTools` package and its `ChessCore`
and `ChessUI` products. See the upstream [MIT license](https://github.com/Trickfest/SwiftChessTools/blob/main/LICENSE)
and [third-party notices](https://github.com/Trickfest/SwiftChessTools/blob/main/NOTICE.md)
for software and chess-piece artwork included in that dependency.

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
status; the app's MIT license does not change it. The bundled PGNs preserve the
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

No Stockfish, Arasan, or other chess engine is planned for this product.
Update this document before adding any dependency, vendored material, bundled
font or artwork, or curated game catalog.

## App Branding

Mark Harris owns the bundled app icon artwork and permits its redistribution
with this project's source. This permission does not extend to using the artwork
as the branding of an independently distributed app.

The [MIT license](LICENSE) covers project software and associated documentation.
It does not grant the right to brand an independent app as the official Chess
Notation Fluency app or imply endorsement. Use a distinct name and icon when
distributing a fork. See [App Icon Source](Design/AppIcon/README.md) for the
checked-in artwork and how the official build uses it.
