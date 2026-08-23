# Training Catalog Resources

This directory contains the app's complete offline training catalog:

- `catalog.json` is the versioned manifest and authoritative game-number,
  entitlement, provenance, feature, packed-offset, and phase-checkpoint index.
- `games.pgnpack` contains the complete anonymized PGNs. Each manifest entry
  points to its exact byte range, whose `Site` tag matches the individual
  Lichess source URL.

The shipping catalog has 5,000 CC0 games selected from the July 2026 Lichess
standard rated archive with `Tools/CatalogCurator`. Exactly two are starter
games; together they keep every practice setting and SAN feature functional
without a purchase. The one-time Full Game Library unlock makes all 5,000
available. Every entry supports Opening, Middlegame, Endgame, and Full Game
practice for White and Black, including 3-, 5-, and 10-round short sessions.

Runtime loading parses only the compact manifest, so Library and Home can
appear promptly. The app reads and parses one packed PGN range when that game is
selected for practice. The focused catalog-integrity test
deliberately performs the more expensive audit of every complete PGN, feature
declaration, and checkpoint.

To add content later:

1. Use `Tools/CatalogCurator` or perform an equivalent provenance and phase
   review.
2. Regenerate the packed resource and stable manifest. Never recycle an ID or
   game number within a released catalog.
3. Keep each source URL unique and its PGN `Site` tag identical to it; keep
   player identities out of both shipped resources.
4. Declare feature tags/occurrences and only strategically credible phase
   starts with enough remaining moves.
5. Run `TrainingCatalogTests`, including the complete replay audit.

No app/session source change should be required for a data-only addition.
