# Step 24 Accessibility Review

Step 24 strengthens the integrated app and then stops for hands-on review. It
does not replace the complete automated gate in Step 25.

## Automated Evidence

The focused iPhone and iPad UI suites exercise:

- system accessibility audits of Home, Practice configuration, live training,
  Progress, Library, Settings, Session Summary, and Import PGN
- representative Light and Dark appearances with Increased Contrast, Reduce
  Transparency, Reduce Motion, and Accessibility 3 Dynamic Type
- reachable multiple-choice answers and deliberate accessibility answer stages
- fixed training geometry in portrait and landscape
- touch-only SAN-keypad behavior and physical-keyboard/keypad switching
- a VoiceOver-specific `Correct` announcement and longer automatic-advance
  dwell

Final focused automation passed 14 of 14 selected iPhone cases. On iPad, four
of four serial system-audit cases and three of three Accessibility 3/live-
training cases passed. The system audits run serially because XCTest can retain
a stale width for native `NavigationSplitView` sidebar rows when several
appearance-mutating audits share a worker; app-owned headings and content
remain in the audit.

The focused Mac suite exercises large-text supporting surfaces, the wide fixed
training stage, physical-keyboard entry and keypad switching, in-window
Settings navigation, and the VoiceOver-specific success dwell. XCTest's
macOS SwiftUI system accessibility audit currently reports failures against
system-owned and internally inconsistent hierarchy nodes, including unlabeled
unknown roles and parent/child mismatches. The five system-audit-only Mac cases
are therefore explicit skips. They are not silently accepted; the Mac VoiceOver
and appearance coverage below is the exit evidence for those items.
Five of five deterministic Mac cases passed, and the five audit-only cases were
reported as explicit skips.

## Hands-On Review

Review the ordinary app, not only Debug fixtures, on iPhone, iPad, and Mac.
Change one accessibility setting at a time so that any problem is easy to
identify. Before changing text size or appearance settings, take a screenshot
of the original setting so it is easy to restore afterward.

### Set Up And Restore The Test Settings

#### iPhone And iPad

**VoiceOver**

1. Before turning VoiceOver on, go to **Settings > Accessibility >
   Accessibility Shortcut** and select **VoiceOver**. This provides a reliable
   way back out.
2. Turn VoiceOver on in **Settings > Accessibility > VoiceOver**, ask Siri to
   "turn on VoiceOver," or triple-click the side button on iPhone / top button
   on iPad. On a device with a Home button, triple-click the Home button.
3. Remember that VoiceOver changes the normal gestures:
   - swipe right or left with one finger to move to the next or previous item
   - double-tap anywhere to activate the selected item
   - swipe with three fingers to scroll
4. When finished, triple-click the same hardware button, ask Siri to "turn off
   VoiceOver," or return to **Settings > Accessibility > VoiceOver** and turn
   it off. If more than one Accessibility Shortcut is selected, choose
   VoiceOver from the menu that appears.

Apple also provides **VoiceOver Tutorial** and **VoiceOver Practice** under
**Settings > Accessibility > VoiceOver**. They are safe places to learn the
gestures before reviewing the app.

**Text, appearance, and motion**

1. For the large-text review, open **Settings > Accessibility > Display & Text
   Size > Larger Text**, turn on **Larger Accessibility Sizes**, and move the
   slider to the third accessibility-size stop beyond the normal range
   (Accessibility 3 / AX3). Return the slider and switch to their recorded
   starting values afterward.
2. **Increase Contrast** and **Reduce Transparency** are in **Settings >
   Accessibility > Display & Text Size**. Test them together, then return both
   switches to their starting values.
3. **Reduce Motion** is in **Settings > Accessibility > Motion**. Turn it off
   again when that review is complete unless it was already enabled.
4. Light and Dark appearance are in **Settings > Display & Brightness**.
   Restore the original appearance, including **Automatic**, if it was enabled.

**Keyboard and Switch Control**

1. With a physical keyboard connected to iPad, turn on **Settings >
   Accessibility > Keyboards & Typing > Full Keyboard Access**. Use Tab and
   Shift-Tab to move, and Space to activate. Turn Full Keyboard Access off when
   finished.
2. Full Keyboard Access satisfies the representative alternative-input review;
   Switch Control is not required in addition to it. If testing Switch Control
   instead, first add **Switch Control** to **Settings > Accessibility >
   Accessibility Shortcut**. Configure a switch, then enable **Settings >
   Accessibility > Switch Control**. Triple-click the side, top, or Home button
   to turn it off. Do not enable Switch Control without first preparing this
   exit shortcut, because normal touch gestures cannot be used to exit it.

#### Mac

**VoiceOver**

1. Press **Command-F5** to turn VoiceOver on. If the Mac uses the function keys
   for hardware controls, use **Fn-Command-F5**. You can also use **System
   Settings > Accessibility > VoiceOver** or ask Siri.
2. The VoiceOver modifier, shown as **VO** in Apple's instructions, is normally
   Control-Option or Caps Lock. Use VO-Right Arrow and VO-Left Arrow to move,
   and VO-Space to activate the selected control.
3. Press **Command-F5** again to turn VoiceOver off. **Option-Command-F5** opens
   the Accessibility Shortcuts panel if another recovery route is needed.

**Text, appearance, and motion**

1. macOS's **System Settings > Accessibility > Display > Text size** preference
   affects compatible apps and system features, but it does not automatically
   resize this app's SwiftUI-owned content. It is therefore expected that the
   native sidebar can change while most app content remains unchanged. The
   injected large-text fixture and focused Mac UI test provide the app-content
   layout evidence; do not treat an unchanged content area under the system
   preference as a failure.
2. **Increase contrast** and **Reduce transparency** are in **System Settings >
   Accessibility > Display**. Restore their original values after the review.
3. **Reduce motion** is in **System Settings > Accessibility > Motion**. Restore
   its original value afterward.
4. Light and Dark appearance are in **System Settings > Appearance**. Restore
   the original appearance, including **Auto**, when finished.

**Keyboard and Switch Control**

1. Turn on **System Settings > Accessibility > Keyboard > Full Keyboard
   Access**. Use Tab and Shift-Tab to move and Space to activate. Turn it off
   afterward.
2. Full Keyboard Access is sufficient for this review. If Switch Control is
   tested instead, enable it in **System Settings > Accessibility > Switch
   Control** and turn it off in the same place when finished; closing its Home
   Panel also turns it off.

Apple's current reference instructions are available for
[VoiceOver on iPhone](https://support.apple.com/guide/iphone/iph3e2e415f/ios),
[VoiceOver on iPad](https://support.apple.com/guide/ipad/ipad9a246898/ipados),
[Accessibility Shortcut on iPhone](https://support.apple.com/guide/iphone/iph3e2e31a5/ios),
[Full Keyboard Access on iPad](https://support.apple.com/guide/ipad/ipad5f765d6f/ipados),
[VoiceOver on Mac](https://support.apple.com/guide/voiceover/turn-voiceover-on-or-off-vo2682/mac),
[Full Keyboard Access on Mac](https://support.apple.com/guide/mac-help/mchlc06d1059/mac),
and [Mac text-size compatibility](https://support.apple.com/guide/mac-help/mchld786f2cd/mac).

### VoiceOver

1. Traverse Home, Practice, Progress, Library and Game Info, Settings,
   Acknowledgements, Import PGN, live training, pause, and Session Summary.
2. Confirm headings, selected choices, values, recovery controls, board squares,
   the current move strip, and disabled or unavailable actions are concise and
   understandable in traversal order.
3. During Read & Play, touch a movable piece directly. Confirm VoiceOver speaks
   the `Move the piece to …` instruction automatically when each new exercise
   becomes ready, rather than moving first to Reveal Move. Then touch a movable
   piece directly. Confirm VoiceOver speaks its piece and square, then double-
   tap to select it. Touch a legal destination, confirm VoiceOver identifies it
   as a legal destination, and double-tap to play and grade the move.
   Interactive boards never add a full-frame
   accessibility container, and actionable squares use native controls, so
   touch exploration should resolve directly to the square under your finger.

   **Hands-on result, August 27, 2026:** Passed on a physical iPhone. VoiceOver
   announced touched pieces and squares, source and legal-destination
   double-taps made repeated moves, and the user completed a full three-round
   Read & Play exercise successfully.

   **Hands-on follow-up, August 28, 2026:** Passed on the physical iPhone. Each
   newly actionable Read & Play exercise spoke its spelled-out move instruction
   before the recovery controls, and the user continued to select pieces and
   complete moves through the board's native VoiceOver controls.
4. During Watch & Write, confirm automatic playback describes the physical
   move by piece, source square, and destination square without speaking the
   canonical SAN answer. Check a capture or special move when practical.
   Explore the resulting read-only board square by square, then activate
   Replay Move and confirm it repeats the same physical description. Future SAN
   must remain hidden until the learner answers or reveals it.
5. Wherever the app intentionally displays SAN, confirm VoiceOver spells its
   characters and punctuation instead of pronouncing it as a word. Check a Read
   & Play prompt, a played move-strip cell, a multiple-choice answer or SAN
   answer field, and revealed feedback. In particular, confirm `Ra5` is heard
   as `R A 5`.

   **Hands-on result, August 28, 2026:** Passed on the physical iPhone. Automatic
   and replayed Watch & Write moves gave useful physical-move descriptions, the
   result board remained explorable, and visible SAN was spoken character by
   character. Focused Mac, iPhone, and iPad regressions also pass.
6. Submit a correct answer. Confirm VoiceOver announces `Correct`, the state
   remains perceivable for roughly 1.8 seconds, and then the app advances
   without another action. Check both the notation keypad's Check Answer action
   and a correct multiple-choice answer. When Session Summary appears, confirm
   focus moves to the result heading and never announces internal design state.

   **Hands-on result, August 28, 2026:** Passed on a physical iPhone after the
   app supplemented SwiftUI's VoiceOver environment with the physical runtime
   state, posted `Correct` at high speech priority, focused the Session Summary
   result, and omitted UI-automation state markers from ordinary launches.

   **iPad platform sign-off, August 28, 2026:** Passed on a physical iPad Pro.
   The user completed the hands-on VoiceOver smoke review and approved the iPad
   experience.

   **Mac platform sign-off, August 28, 2026:** Passed on a physical Mac. The
   user completed and approved the hands-on VoiceOver smoke review. VoiceOver
   review is now accepted across iPhone, iPad, and Mac; the remaining checklist
   sections below are still open.

### Text, Appearance, And Motion

1. On iPhone and iPad, review the main surfaces at Accessibility 3 Dynamic
   Type. Confirm text is readable without clipping and ordinary browsing
   screens remain scrollable. On Mac, rely on the injected large-text fixture
   and focused UI test described above because the system Text Size preference
   does not automatically resize this app's SwiftUI-owned content.

   **Hands-on result, August 29, 2026:** Passed on a physical iPhone and iPad
   Pro. The user increased text into the accessibility range and found the app
   readable and correctly laid out on both platforms. The Mac system preference
   changed the system-owned sidebar but not most app-owned text, which is
   expected platform behavior rather than a failed app check.
2. Review Light and Dark Mode on iPhone, iPad, and Mac.

   **Hands-on result, August 29, 2026:** Passed on all three platforms.
3. Enable Increase Contrast and Reduce Transparency. Confirm selection,
   success, error, reveal, and disabled states remain clear.

   **Hands-on result, August 29, 2026:** Passed on iPhone, iPad, and Mac.
4. Enable Reduce Motion and repeat a short practice session. Confirm task
   changes remain understandable without depending on motion.

   **Hands-on result, August 29, 2026:** Passed.
5. Confirm no status depends on color alone; text, symbols, borders, and
   selection traits carry the same meaning.

   **Hands-on result, August 29, 2026:** Passed as part of the contrast and
   appearance review.

### Interaction

1. On iPhone and iPad, confirm every essential control has a comfortable touch
   target, all multiple-choice answers are reachable, and the app SAN keypad
   remains operable in both orientations.

   **Hands-on result, August 29, 2026:** Passed on iPhone and iPad.
2. With an attached iPad keyboard and on Mac, use Tab or standard keyboard
   navigation where the platform provides it. Type SAN, press Return to check,
   show and hide the app keypad, and confirm the partial answer is preserved.

   **Hands-on result, August 29, 2026:** Passed on Mac after Full Keyboard
   Access was enabled. On the current physical iPad, Full Keyboard Access can
   traverse the rest of the app but skips the complete fixed response bar: SAN
   answer, keypad toggle, Replay Move, and Reveal Move. Multiple attempted
   SwiftUI focus corrections passed simulator structure checks but did not
   change that physical-device behavior. The user chose to defer the limitation
   and retain the proven SAN-input implementation. The exact unverified
   experiment is preserved at
   `branch/ipad-full-keyboard-access-tab-order-experiment-2026-08-30` commit
   `6f51fec` for a future iPadOS retest.

   **Post-rollback verification, August 30, 2026:** Passed on physical hardware.
   On iPad, hardware-keyboard SAN entry and Return work, showing and hiding the
   app keypad preserves the partial answer, and touch-only keypad entry remains
   functional. On Mac, SAN entry and keypad toggling also work. This verifies
   the retained input implementation without changing the deferred iPad Full
   Keyboard Access Tab limitation.
3. On iPad and Mac, inspect pointer and hover feedback for buttons, Library
   rows, recovery controls, and the board. Confirm the pointer does not imply an
   unavailable action.

   **Hands-on result, August 30, 2026:** Passed on physical iPad and Mac. iPad
   showed its standard pointer hover feedback. Mac behavior matched native
   platform expectations: controls remained accurate and usable without
   requiring an iPad-style universal hover animation, and no pointer treatment
   implied an unavailable action.
4. Use Full Keyboard Access or Switch Control on a representative touch device
   to reach the primary action, answer controls, Replay, Reveal, pause, and exit.

   **Deferred, August 29, 2026:** Full Keyboard Access reaches ordinary iPad
   controls but not the fixed training response bar described in item 2. This
   remains an accepted known limitation pending a future platform retest or a
   smaller independently proven implementation.

## Exit

**Accepted August 30, 2026:** The user completed and approved this hands-on
visual and accessibility review. Step 24 is complete, with the physical-iPad
Full Keyboard Access Tab limitation explicitly accepted and deferred as noted
above. Release-only confirmation that the Debug design-fixture brush is absent
remains part of the later release gate.
