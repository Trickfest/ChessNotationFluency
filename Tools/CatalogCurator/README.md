# Catalog Curator

`CatalogCurator` turns the official Lichess standard rated-game archive into a
small, reviewable set of candidate PGNs and matching catalog-manifest entries.
It is an offline development tool; it is not included in the application. The
archive is processed as a stream, so future catalog additions do not require
loading an entire monthly database into memory.

The package uses the same macOS 26 minimum as `ChessCore` and depends on the
local sibling `SwiftChessTools` checkout. Its filters intentionally favor
complete standard games that can support useful Opening, Middlegame, Endgame,
and Full Game practice:

- both players rated at least the requested floor
- normal termination and 72 through 180 source plies
- no more than two selected games with the same opening tag
- a middlegame candidate with both queens and at least eight non-pawn,
  non-king pieces still present
- a later queenless endgame with one through four non-pawn, non-king pieces
  and at least four pawns
- at least 21 plies remaining after every selected phase start

Those rules generate candidates; they do not replace human review. Review
`report.md`, the retained FENs, source tags, and complete PGNs before merging
the generated entries. The app's full `TrainingCatalogValidator` then parses
and replays every accepted game and verifies every declared feature and
checkpoint.

## Usage

Download and decompress a CC0 Lichess standard rated archive outside the
repository. For the current v1 catalog, the source is January 2013:

```sh
curl -L --fail \
  https://database.lichess.org/standard/lichess_db_standard_rated_2013-01.pgn.zst \
  -o /private/tmp/lichess-2013-01.pgn.zst
zstd -d /private/tmp/lichess-2013-01.pgn.zst \
  -o /private/tmp/lichess-2013-01.pgn
```

Build and run the curator from this directory. The example requests 44
candidates with both ratings at least 1600:

```sh
swift build --configuration release --disable-sandbox
.build/release/CatalogCurator \
  /private/tmp/lichess-2013-01.pgn \
  /private/tmp/cnf-catalog-candidates \
  44 \
  1600
```

The output directory contains:

- `pgn/`: one complete source PGN per candidate
- `catalog-additions.json`: manifest entries ready for review and a mechanical
  merge into `catalog.json`
- `report.md`: opening, ply count, source URL, and the candidate middlegame and
  endgame FENs

After review, copy accepted PGNs into
`ChessNotationFluencyCore/Resources/TrainingCatalog`, merge the manifest
entries, and run the focused catalog tests. No session or UI source change is
needed when adding another data entry.

The source archive and individual source URLs remain governed by Lichess's CC0
database terms documented in `THIRD_PARTY.md`.
