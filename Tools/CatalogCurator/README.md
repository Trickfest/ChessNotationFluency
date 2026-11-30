# Catalog Curator

`CatalogCurator` turns an official Lichess standard rated-game archive into the
packed catalog and manifest shipped by the app.
It is an offline development tool; it is not included in the application. The
archive is processed as a stream, so future catalog additions do not require
loading an entire monthly database into memory.

The package uses the same macOS 26 minimum as `ChessCore` and depends on the
local sibling `SwiftChessTools` checkout. Its filters intentionally favor
complete standard games that can support useful Opening, Middlegame, Endgame,
and Full Game practice:

- both players rated at least the requested floor
- normal termination and 72 through 180 source plies
- a diversity cap of 50 selected games with the same opening tag in a
  5,000-game catalog
- a middlegame candidate with both queens and at least eight non-pawn,
  non-king pieces still present
- a later queenless endgame with one through four non-pawn, non-king pieces
  and at least four pawns
- at least 21 plies remaining after every selected phase start

The curator replaces player handles with `White` and `Black` to keep the in-app
display family-friendly. It preserves each original Lichess link in the PGN
`Site` tag and the manifest, so the games are still traceable to their public
source records. It also assigns stable game numbers, records offsets into the
packed PGN resource, and marks two reference games whose combined moves cover
every supported SAN feature. The first reference uses a capture for its
middlegame checkpoint so the Replay recovery check can verify that the captured
piece reappears before the move is replayed. The full `TrainingCatalogValidator`
can replay every accepted game and verify each declared feature and checkpoint.

## Usage

Download a CC0 Lichess standard rated archive outside the repository. The v1
shipping catalog uses July 2026:

```sh
curl -L --fail \
  https://database.lichess.org/standard/lichess_db_standard_rated_2026-07.pgn.zst \
  -o /private/tmp/lichess-2026-07.pgn.zst
```

Build and stream the decompressed archive through the curator. The example
requests 5,000 games with both ratings at least 1600:

```sh
swift build --configuration release --disable-sandbox
zstd -dc /private/tmp/lichess-2026-07.pgn.zst | \
  .build/release/CatalogCurator \
  - \
  /private/tmp/cnf-catalog-candidates \
  5000 \
  1600 \
  https://database.lichess.org/standard/lichess_db_standard_rated_2026-07.pgn.zst
```

The output directory contains:

- `games.pgnpack`: complete PGNs with generic player labels concatenated for
  efficient offline random access
- `catalog.json`: schema-versioned metadata, reference-game labels, packed
  offsets, provenance, features, and phase checkpoints
- `report.md`: selection totals, source archive, opening diversity, and starter
  coverage

After review, replace `catalog.json` and `games.pgnpack` in
`ChessNotationFluencyCore/Resources/TrainingCatalog` and run the focused catalog
tests. Delete the downloaded monthly archive after successful generation; it is
not a repository resource.

The source archive and catalog game scores are Lichess CC0 data. See the
[third-party notices](../../THIRD_PARTY.md) for source and attribution details.
