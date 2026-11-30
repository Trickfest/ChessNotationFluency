# Bundled Content

The production catalog is stored with the app-owned framework resources at
`ChessNotationFluencyCore/Resources/TrainingCatalog` so its packed PGNs and
manifest are available to both the application and catalog-validation tests.
All 5,000 games are available offline by default. They were selected for
notation, phase, and session variety rather than historical significance.
The bundled app shows generic player labels for family-friendly display while
the catalog preserves the original game links for provenance.

See the [third-party notices](../THIRD_PARTY.md) for Lichess CC0 attribution
and the [curator guide](../Tools/CatalogCurator/README.md) for the repeatable
generation and review workflow. Catalog updates regenerate the packed PGN
resource and manifest, then run full catalog validation; they should not
require session-code changes.
