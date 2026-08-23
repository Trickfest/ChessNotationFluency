# Bundled Content

The production catalog is stored with the app-owned framework resources at
`ChessNotationFluencyCore/Resources/TrainingCatalog` so its packed PGNs and
manifest are available to both the application and catalog-validation tests.
Step 21 replaces the development catalog with two fully functional starter
games and an anonymized 5,000-game offline catalog selected for notation,
phase, and session variety rather than historical significance.

See `THIRD_PARTY.md` for their Lichess CC0 provenance and
`Tools/CatalogCurator/README.md` for the repeatable candidate-generation and
review workflow. Catalog updates regenerate the packed PGN resource and
manifest, then run full catalog validation; they must not require session-code
changes.
