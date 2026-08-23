# Step 22 Polish Checklist

This is the temporary working checklist for the Step 22 application-polish
pass. Suggestions are collected here before implementation so they can be
reviewed and completed together. No checklist item is authorization to change
the product until the user approves the consolidated implementation pass.

## Status

- `Pending`: recorded for the future implementation pass
- `Complete`: implemented and ready for review
- `Approved`: accepted during hands-on review

## Requested Changes

### 1. Remove the redundant game-inclusion explanation

**Status:** Complete

Remove the entire **Why it is included** section from the Game Library's game
details on iPhone, iPad, and Mac. The current explanation is identical for all
5,000 catalog games—“Selected for opening, middlegame, endgame, and
complete-game notation practice.”—so it does not help distinguish one game
from another.

Acceptance criteria:

- Game details no longer display the **Why it is included** heading or its
  boilerplate explanation.
- The neighboring game metadata and notation-coverage content retain their
  current layout and behavior.

### 2. Shorten the Home introduction

**Status:** Approved

Replace the Home screen's separate headline and explanatory sentence with the
single sentence **“Practice notation with real games.”** on iPhone, iPad, and
Mac. This preserves a brief introduction while reclaiming vertical space on
compact iPhone screens.

Acceptance criteria:

- Home displays **“Practice notation with real games.”** as its sole main
  introductory sentence.
- The former **“A few moves go a long way.”** headline and its explanatory
  sentence no longer appear.
- The change applies to the shared Home view on iPhone, iPad, and Mac.

### 3. Simplify and expand the Lichess acknowledgement

**Status:** Complete

Replace the current Lichess catalog explanation with this concise copy:

> The bundled training catalog was curated from the Lichess open game
> database. A monthly donation is also made to support Lichess.

Remove the sentence about omitted player names and privately retained source
identifiers. Keep the existing CC0 attribution and non-affiliation disclaimer.
Add a third link labeled **Support Lichess** that opens Lichess's official
donation page at <https://lichess.org/patron>.

Acceptance criteria:

- The concise two-sentence acknowledgement appears on iPhone, iPad, and Mac.
- No user-facing copy discusses omitted player names or private provenance
  identifiers.
- The existing **Lichess open database** and **CC0 1.0 Universal** links remain.
- A **Support Lichess** link opens <https://lichess.org/patron>.
- The CC0 explanation and the statement that Chess Notation Fluency is not
  affiliated with or endorsed by Lichess remain visible.
- On Mac, Acknowledgements uses the main window's normal navigation stack and
  standard back navigation.

### 4. Establish a strict public profile format version 1

**Status:** Complete

Treat the current complete Fluency Profile structure as the first public
profile format. Remove development-only migration behavior rather than carrying
it into the initial release.

Implementation requirements:

- Change `FluencyProfile.currentSchemaVersion` from `2` to `1`.
- Require an explicitly encoded schema version of exactly `1` when decoding.
- Require every field belonging to the public version-1 format instead of
  supplying compatibility defaults for missing legacy fields.
- Remove tests for migrating schema-zero or other development-era profiles.
- Add tests proving that current version-1 profiles round-trip and that missing,
  version-zero, and unsupported future versions are rejected.
- Start the public profile on a clean private document path so schema-version-2
  development data is ignored without adding migration or automatic deletion
  behavior to the shipped app.
- Remove the user-facing **Profile format** row from Settings because the schema
  number is an internal implementation detail.
- Discard incompatible pre-release development profiles and create a clean
  current profile rather than adding migration code for them. Clear obsolete
  development profile data from local and private iCloud storage as needed
  before release.

Acceptance criteria:

- Newly saved profiles identify themselves as schema version `1`.
- Only the complete public version-1 document shape is accepted.
- No profile migration or legacy-field fallback code remains.
- Settings no longer displays a profile-format version.
- Current-version profile saving, iCloud synchronization, statistics, and reset
  behavior remain unchanged.

### 5. Simplify the Storage settings section

**Status:** Complete

Rename **Profile & Storage** to **Storage** and remove the separate **Active
profile** row. The product has one hidden, app-managed Fluency Profile, so a
fixed profile name reads like a selector without offering a meaningful choice.
Keep the useful location, practice-history, recent-session, and explanatory
storage details. The internal **Profile format** row is removed by item 4.

Acceptance criteria:

- Settings displays a section titled **Storage** on iPhone, iPad, and Mac.
- **Active profile** and **Profile format** are not shown.
- Storage location, saved exercise count, recent-session count, and the private
  iCloud/local-storage explanation remain available.

### 6. Keep Mac Settings in the main product window

**Status:** Complete

Replace the separate native Mac Settings utility window with the same Settings
destination used in the iPad sidebar. Preserve the standard application-menu
**Settings…** command and Command-Comma shortcut, but route both to Settings in
the single main product window. Keep the separated Settings sidebar row and use
ordinary main-window navigation for Acknowledgements and Privacy.

Acceptance criteria:

- Selecting Settings in the Mac sidebar displays Settings in the main client
  area without opening another window.
- **Chess Notation Fluency > Settings…**, Command-Comma, and **Go > Settings**
  reopen the main window when needed and select the same destination.
- Acknowledgements and Privacy push within the main detail navigation stack and
  provide standard back navigation.
- iPhone's Settings sheet and iPad's Settings sidebar detail remain unchanged.
