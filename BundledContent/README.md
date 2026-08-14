# Bundled Content

The production catalog is stored with the app-owned framework resources at
`ChessNotationFluencyCore/Resources/TrainingCatalog` so its PGNs and manifest
are available to both the application and catalog-validation tests. The four
initial games are selected for notation coverage, not historical significance.

See `THIRD_PARTY.md` for their Lichess CC0 provenance. Adding a game requires a
PGN plus manifest metadata and validation; it must not require session-code
changes.
