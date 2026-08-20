# Training Catalog Resources

This directory contains the app's complete offline training catalog:

- `catalog.json` is the versioned manifest and the authoritative stable-ID,
  provenance, feature, and phase-checkpoint index.
- Each referenced `.pgn` is a complete standard game whose `Site` tag matches
  the manifest's individual Lichess source URL.

The current catalog has 48 CC0 games. The first four were the functional-slice
foundation; the additional 44 were selected from the January 2013 Lichess
standard rated archive with `Tools/CatalogCurator` and reviewed as the Step 17
v1 breadth candidate. The added games each retain Opening, Middlegame, Endgame,
and Full Game eligibility for White and Black, including 3-, 5-, and 10-round
short sessions.

Runtime loading parses only the manifest and PGN header metadata while retaining
the bundled PGN text, so Library and Home can appear promptly. A game is parsed
and replayed when selected for practice. The focused catalog-integrity test
deliberately performs the more expensive audit of every complete PGN, feature
declaration, and checkpoint.

To add content later:

1. Use `Tools/CatalogCurator` or perform an equivalent provenance and phase
   review.
2. Add the complete PGN and one stable manifest entry. Never recycle an ID.
3. Keep the source URL unique and the PGN `Site` tag identical to it.
4. Declare feature tags/occurrences and only strategically credible phase
   starts with enough remaining moves.
5. Run `TrainingCatalogTests`, including the complete replay audit.

No app/session source change should be required for a data-only addition.
