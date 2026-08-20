# Third-Party Software And Content

The app depends on the sibling `../SwiftChessTools` package and its `ChessCore`
and `ChessUI` products. `SwiftChessTools` is MIT licensed; its own license and
attribution files remain authoritative.

## Lichess Game Scores

The offline training catalog includes 48 standard-chess game scores selected
from the Lichess January 2013 standard rated-game database. The first four
functional-slice games are:

- <https://lichess.org/iinnkv77>
- <https://lichess.org/vb3w3rmn>
- <https://lichess.org/rgzzk0ax>
- <https://lichess.org/8aeug3yh>

The other 44 individual source URLs and stable resource identifiers are recorded
in `ChessNotationFluencyCore/Resources/TrainingCatalog/catalog.json`; every
bundled PGN retains the identical URL in its `Site` tag.

The source archive for all 48 games is
<https://database.lichess.org/standard/lichess_db_standard_rated_2013-01.pgn.zst>.
Lichess database exports are released under the Creative Commons CC0 public
domain dedication: <https://database.lichess.org/>. The bundled PGNs preserve
the source Site URL and player, event, date, result, rating, opening, time
control, and termination tags.

The catalog metadata documents why each game was selected and the exact plies
used for notation and phase coverage. `Tools/CatalogCurator` records the
candidate-selection criteria and repeatable workflow. Future curated PGNs must
likewise record their source and redistribution basis; do not add a game merely
because it can be downloaded from a chess site.

No Stockfish, Arasan, or other chess engine is planned for this product.
Update this document before adding any dependency, vendored material, bundled
font or artwork, or curated game catalog.
