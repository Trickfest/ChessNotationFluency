# Step 23 Hands-On Review Checklist

This working checklist records refinements identified during hands-on review of
personal PGN import and the surrounding Library experience. The user authorized
the consolidated refinement pass on August 24, 2026.

Overall status: Step 23 received hands-on approval on August 24, 2026. The
manual Release check for the compiled-out design brush remains deliberately
deferred to the later release gate.

## Status

- `Pending`: recorded for the future implementation pass
- `Complete`: implemented and ready for review
- `Approved`: accepted during hands-on review

## Refinements

### 1. Open the PGN import sheet at its useful height on iPhone and iPad

**Status:** Approved

The import sheet initially opens too short on iPhone and iPad, hiding the PGN
entry controls until the learner manually expands it. Present it at the useful
expanded height immediately. The Mac presentation already behaves correctly
and does not require a change.

### 2. Debounce Game Library search

**Status:** Approved

Keep live search without an Apply action, but delay catalog filtering until the
learner pauses typing briefly. Typing must remain responsive with the 5,000-game
catalog, and only the latest search text should be evaluated after the debounce
interval.

### 3. Make Import PGN discoverable at the top of the Library

**Status:** Approved

Move the in-list Import PGN affordance to the top of the Game Library so it
does not require scrolling through a large included or imported collection.
Preserve the existing toolbar import action for knowledgeable users and the
Full Game Library entitlement boundary.

### 4. Hide the design-fixture brush in non-Debug builds

**Status:** Complete

Retain the design-state browser and its brush entry points in Debug builds for
fixture, appearance, and accessibility review. Compile the brush affordances
out of non-Debug builds so Release and App Store builds cannot display an inert
internal-development control.

Acceptance criteria:

- Debug builds continue to expose the design-state browser from the existing
  browsing, training, pause, profile-resolution, and summary locations.
- Release builds display neither the brush icon nor the Design command menu.
- Design-state and appearance overrides remain in-memory Debug tooling and do
  not persist across application launches.

### 5. Refresh the Debug design-fixture catalog for personal PGN import

**Status:** Complete

Replace development-era profile and Import PGN explanation metadata with the
current Storage and working-import terminology. Preserve the ready import sheet
and add deterministic multi-game success, all-duplicate, and validation-error
fixtures. Keep simple static Acknowledgements and Privacy destinations out of
the catalog; they remain directly reachable from the Settings fixture and do
not represent difficult or structurally distinct states.

### 6. Make file selection stage PGN text for explicit import

**Status:** Complete

Use the same temporary PGN editor for pasted text and selected files on every
platform. Choosing a file populates the editor without importing it. `Import`
is the only action that validates and saves; a successfully processed import
clears the editor while keeping the sheet open for another game, and a failure
retains the text. Keep the editor at a stable internally scrolling height so a
long game cannot bury its actions. Use a prominent upper-right checkmark on
iPhone and iPad and the native lower-right `Done` button on Mac. Both controls
only dismiss the sheet and discard unimported staged text.
