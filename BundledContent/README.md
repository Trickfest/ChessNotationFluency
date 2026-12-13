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

## Play & Record endgames

From the repository root, run `bash Scripts/prepare-syzygy.sh` before the
first Xcode build. This developer-only step fetches missing files over HTTPS,
checks them and stores them in ignored `BundledContent/Syzygy/`. Keep that
directory free of other files. Re-run with `--verify` to check it offline, or
with `--verify /path/to/Syzygy` to check a built copy. Both Xcode schemes
bundle the verified folder and manifest. Users never need to download data.

[Syzygy-v1.tsv](Syzygy-v1.tsv) pins byte counts and SHA-256 from the
[Lichess standard tablebase mirror](https://tablebase.lichess.ovh/tables/standard/)
(`bytes.tsv` and `sha256`, using `3-4-5-wdl` and `3-4-5-dtz`, not `dtz-nr`).
There are 40 WDL and 40 DTZ files, totaling 50,577,152 bytes: all three- and
four-piece endings plus KRPvKR, KQRvKR, KRRvKR, KRBvKR and KRNvKR.
See the [generator's terms for the generated tables](https://github.com/syzygy1/tb#terms-of-use).
No generator code is included. ArasanEmbedded supplies its own Fathom reader.

The app checks the installed set before first analysis. If verification fails,
normal engine evaluation is still available. A search hit below the root
does not qualify the displayed position for a tablebase verdict.
