# Step 26 Device And Workflow Checklist

Status: Complete on August 31, 2026.

The user completed the concise hands-on review with current `main` development
builds on the same iCloud account and approved all seven groups:

1. iPhone practice in representative Mixed, Board-to-SAN, SAN-to-Board, typed,
   multiple-choice, White, and Black paths, with truthful Session Summary and
   Progress results.
2. iPad adaptation in portrait, landscape, and a narrowed multitasking layout,
   with the previously approved physical-keyboard behavior retained.
3. Mac practice with typed SAN, board interaction, keyboard, pointer, menus,
   Library, and Settings behavior.
4. Lifecycle behavior: backgrounding preserves the active in-memory session,
   terminating does not offer to restore unfinished work, and completed history
   remains durable.
5. Sequential iCloud synchronization across iPhone, iPad, and Mac, including an
   offline session followed by reconnection and eventual synchronization.
6. Personal PGN import, cross-device appearance, practice, deletion, and
   synchronized removal.
7. Reset Statistics on one device, truthful empty Home and Progress states, and
   propagation to the other devices.

The review deliberately reused accepted evidence from Steps 19, 21, 23, and 24
instead of repeating disruptive iCloud sign-out tests or manually hunting every
notation feature already covered by the exhaustive catalog audit. In particular,
the user did not need to sign out of iCloud merely to reproduce the automated
local-fallback cases.

Two issues found immediately after the seven-group review were treated as Step
26 blockers before closeout. App commit `8776ac1` corrected verified-purchase
delivery and prevented asynchronous imported-game loading from changing the
Library's selected scope. Shared SwiftChessTools commit `24c66f6` made selecting
a different friendly piece restart SAN-to-Board source selection without
recording a mistake. The user verified the resulting behavior and approved the
friendly-piece interaction.

Step 25 supplies the complete automated cross-platform and Release-artifact
evidence. With that gate passing, the hands-on matrix approved, follow-up defects
resolved, and no generated products or private configuration introduced by the
review, Step 26's exit gate is satisfied. Step 27 release preparation is next.
