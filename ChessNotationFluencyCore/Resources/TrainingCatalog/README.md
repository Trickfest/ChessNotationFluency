# Training Catalog Resources

This directory contains the app's complete offline training catalog:

- `catalog.json` is the versioned manifest and authoritative game-number,
  provenance, feature, packed-offset, and phase-checkpoint index.
- `games.pgnpack` contains complete PGNs with generic `White` and `Black`
  player labels for family-friendly display. Each manifest entry points to
  its exact byte range; the PGN's `Site` tag matches the original Lichess game
  link, so the game is still traceable to its public source record.

The shipping catalog has 5,000 CC0 games selected from the July 2026 Lichess
standard rated archive with [CatalogCurator](../../../Tools/CatalogCurator/README.md).
All 5,000 are available by default. The `starter` and `full` catalog labels
are retained as metadata, not purchase gates. The two `starter` entries
provide representative validation coverage across practice settings and SAN
features. Every entry supports Opening, Middlegame, Endgame, and Full Game
practice for White and Black, including 3-, 5-, and 10-round short sessions.

Runtime loading parses the manifest without loading every PGN. The app reads
and parses one packed range when that game is selected for practice. The
focused catalog tests check the manifest and replay representative PGNs; see
the [validation guide](../../../Docs/Validation.md) for the exhaustive audit
required after shipping catalog, canonical SAN, or distractor changes.

To add content later:

1. Use CatalogCurator or perform an equivalent provenance and phase
   review.
2. Regenerate the packed resource and stable manifest. Never recycle an ID or
   game number within a released catalog.
3. Keep each source URL unique and its PGN `Site` tag identical to it. Use
   generic player labels for the bundled display; do not add player handles to
   the current resources.
4. Declare feature tags/occurrences and only strategically credible phase
   starts with enough remaining moves.
5. Run `TrainingCatalogTests` and follow the exhaustive catalog audit policy
   in the validation guide.

No app/session source change should be required for a data-only addition.
