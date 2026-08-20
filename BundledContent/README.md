# Bundled Content

The production catalog is stored with the app-owned framework resources at
`ChessNotationFluencyCore/Resources/TrainingCatalog` so its PGNs and manifest
are available to both the application and catalog-validation tests. The four
initial games remain the functional-slice foundation; Step 17 expands the
offline base catalog to 48 games selected for notation, phase, and session
variety rather than historical significance.

See `THIRD_PARTY.md` for their Lichess CC0 provenance and
`Tools/CatalogCurator/README.md` for the repeatable candidate-generation and
review workflow. Adding a game requires a PGN plus manifest metadata and full
catalog validation; it must not require session-code changes.
