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

**Status:** Pending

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
