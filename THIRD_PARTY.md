# Third-Party Software And Content

The app depends on the sibling `../SwiftChessTools` package and its `ChessCore`
and `ChessUI` products. `SwiftChessTools` is MIT licensed; its own license and
attribution files remain authoritative.

## Lichess Game Scores

The offline training catalog includes 5,000 standard-chess game scores selected
from the Lichess July 2026 standard rated-game database. Individual source URLs,
stable identifiers, and game numbers are recorded in
`ChessNotationFluencyCore/Resources/TrainingCatalog/catalog.json`; every packed
PGN retains the identical URL in its `Site` tag.

The source archive is
<https://database.lichess.org/standard/lichess_db_standard_rated_2026-07.pgn.zst>.
Lichess database exports are released under the Creative Commons CC0 public
domain dedication: <https://database.lichess.org/>. The bundled PGNs preserve
the source Site URL, event, date, result, rating, opening, time control, and
termination tags. Player names and other player-identity tags are omitted from
the bundled copy; opening and stable game number identify games in the app.
Source URLs and stable identifiers remain private catalog-maintenance metadata
and are not presented as per-game links. The app credits the Lichess open
database and CC0 centrally in Settings > Acknowledgements.

The catalog metadata documents why each game was selected and the exact plies
used for notation and phase coverage. `Tools/CatalogCurator` records the
candidate-selection criteria and repeatable workflow. Future curated PGNs must
likewise record their source and redistribution basis; do not add a game merely
because it can be downloaded from a chess site.

No Stockfish, Arasan, or other chess engine is planned for this product.
Update this document before adding any dependency, vendored material, bundled
font or artwork, or curated game catalog.
