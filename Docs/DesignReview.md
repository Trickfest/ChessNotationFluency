# Chess Notation Fluency Design Review

Status: Approved August 13, 2026. This is the retained Phase 3 Steps 5 and 6
sign-off record and regression-review worksheet.

## What This Review Approves

Approval covers the permanent information architecture, control placement,
visual language, adaptive layouts, and significant user-visible states on
iPhone, iPad, and Mac. Approval allows Phase 4 business and game logic to begin.

Approval did **not** certify the sample values or fixture transitions as real
product behavior. The explicit fixture mode remains deterministic and
nonfunctional even though ordinary launches now implement the catalog-backed
Steps 8–15 learning loop. Persistence, Progress history, iCloud access, file
coordination, purchases, and content unlocks remain later work.

The interactive SAN-to-Board fixture uses a fixed presentation transition: an
illegal attempt demonstrates the illegal-move treatment, while any legal
attempt demonstrates the accepted-move treatment. It does not compare the move
with the SAN prompt. Review the separate wrong-move fixture through the design
browser; ordinary live sessions now exercise real move correctness.

The authoritative visual language and complete fixture catalog are in
[DesignSystem.md](DesignSystem.md). The approved route and placement model is in
[InformationArchitecture.md](InformationArchitecture.md).

## Prepare A Review Build

1. Build and run the Debug configuration.
2. Run `Scripts/validate.sh` before treating a build as a review candidate.
3. Record the Git commit or worktree description, Xcode version, OS versions,
   devices/simulators, and date in the sign-off record below.
4. Review the default Home-to-practice journey once without fixture shortcuts.
5. Use the design browser or direct launch arguments for the exhaustive state
   sweep.

The paintbrush fixture badge opens the debug design-state browser from the main
browsing, launch/profile, and summary surfaces. On Mac, choose **Design > State
Browser…** or press Shift-Command-D. Search by title, detail, or raw identifier;
Previous and Next follow catalog order.

Focused training does not need to expose a permanent debug control. Select its
state before entering training, use the Mac Design menu, or launch it directly.

## Repeatable Direct Launch

Pass a raw catalog identifier after `-designState`. For example:

```sh
xcrun simctl launch --terminate-running-process <SIMULATOR-UDID> \
  com.trickfest.ChessNotationFluency \
  -designState training-b2san-keypad-black-middlegame \
  -designColorScheme dark \
  -designDynamicType accessibility3
```

Launch the built Mac app with the same fixture:

```sh
open -n .build/xcode-validation/macos/Build/Products/Debug/ChessNotationFluency.app \
  --args \
  -designState training-b2san-keypad-black-middlegame \
  -designColorScheme dark \
  -designDynamicType accessibility3
```

On Mac, direct `settings-*` launches preview the settings content inside the
main fixture host. Review the permanent placement through the separated
Settings sidebar row or **Chess Notation Fluency > Settings…** command
(Command-Comma), all of which select Settings in the main window.

Available overrides are:

| Argument | Values or effect |
| --- | --- |
| `-designState` | Any of the 35 raw identifiers in `DesignSystem.md` |
| `-designColorScheme` | `system`, `light`, or `dark` |
| `-designDynamicType` | `xxxlarge`, `xxxl`, or `accessibility3` |
| `-designContrastIncreased` | Records the increased-contrast fixture intent |
| `-designReduceTransparency` | Records the reduced-transparency fixture intent |
| `-designReduceMotion` | Records the reduced-motion fixture intent |

Color scheme and Dynamic Type are active preview overrides. The three intent
flags do not replace the real accessibility settings. Repeat the relevant rows
with the operating system setting enabled before signing off.

## Baseline Journey

Review this path on all three platforms before the state-by-state sweep:

1. Launch into Home with the sample profile.
2. Confirm Start Practice is the unambiguous primary action.
3. Open Customize Practice and inspect both Board-to-SAN and SAN-to-Board.
4. Start a representative practice session.
5. Inspect board, prompt, scoresheet, answer controls, Game Info, and Pause.
6. Resume, exercise a fixture answer state, and reach completion.
7. Inspect the completed and early-exit summaries.
8. Return to Home and visit Progress, Library, the locked/unlocked Import PGN
   states, and Settings Acknowledgements.

At every step, distinguish “the route and control are correct” from “the
underlying feature works.”

## Complete Scenario Matrix

Mark each cell Pass, Issue, or N/A and link any evidence or issue. Unless a row
is genuinely platform-specific, it must be reviewed on all three platforms.

| Scenario identifier | iPhone | iPad | Mac | Evidence or issue |
| --- | --- | --- | --- | --- |
| `welcome` | [ ] | [ ] | [ ] | |
| `profile-resolving` | [ ] | [ ] | [ ] | |
| `profile-unavailable-icloud` | [ ] | [ ] | [ ] | |
| `settings-icloud-storage` | [ ] | [ ] | [ ] | |
| `settings-local-storage` | [ ] | [ ] | [ ] | |
| `home` | [ ] | [ ] | [ ] | |
| `practice-board-to-san` | [ ] | [ ] | [ ] | |
| `practice-san-to-board` | [ ] | [ ] | [ ] | |
| `practice-unavailable` | [ ] | [ ] | [ ] | |
| `progress-empty` | [ ] | [ ] | [ ] | |
| `progress-populated` | [ ] | [ ] | [ ] | |
| `library-populated` | [ ] | [ ] | [ ] | |
| `game-info-library` | [ ] | [ ] | [ ] | |
| `game-info-contextual` | [ ] | [ ] | [ ] | |
| `import-pgn` | [ ] | [ ] | [ ] | |
| `import-pgn-success` | [ ] | [ ] | [ ] | |
| `import-pgn-duplicate` | [ ] | [ ] | [ ] | |
| `import-pgn-failure` | [ ] | [ ] | [ ] | |
| `training-b2san-typed-white-opening` | [ ] | [ ] | [ ] | |
| `training-b2san-keypad-white-middlegame` | [ ] | [ ] | [ ] | |
| `training-b2san-keypad-black-middlegame` | [ ] | [ ] | [ ] | |
| `training-b2san-choice-white-endgame` | [ ] | [ ] | [ ] | |
| `training-san2board-white-opening` | [ ] | [ ] | [ ] | |
| `training-san2board-black-endgame` | [ ] | [ ] | [ ] | |
| `training-preceding-opponent-orientation` | [ ] | [ ] | [ ] | |
| `training-opponent-move-playing` | [ ] | [ ] | [ ] | |
| `training-answer-correct` | [ ] | [ ] | [ ] | |
| `training-answer-incorrect` | [ ] | [ ] | [ ] | |
| `training-targeted-correction` | [ ] | [ ] | [ ] | |
| `training-board-move-wrong` | [ ] | [ ] | [ ] | |
| `training-board-move-illegal` | [ ] | [ ] | [ ] | |
| `training-exercise-complete` | [ ] | [ ] | [ ] | |
| `training-paused` | [ ] | [ ] | [ ] | |
| `summary-complete` | [ ] | [ ] | [ ] | |
| `summary-ended-early` | [ ] | [ ] | [ ] | |

## Platform And Window Matrix

Use representative devices from every row. “Fits” means that content does not
overlap or clip, the board remains square, the current task is understandable,
and the primary action remains reachable.

| Platform condition | Home/shell | Configuration | Training | Supporting states | Result/evidence |
| --- | --- | --- | --- | --- | --- |
| Smallest supported iPhone, portrait | [ ] | [ ] | [ ] | [ ] | |
| Large iPhone, portrait | [ ] | [ ] | [ ] | [ ] | |
| Smallest supported iPhone, landscape | [ ] | [ ] | [ ] | [ ] | |
| Large iPhone, landscape | [ ] | [ ] | [ ] | [ ] | |
| iPad, full-screen portrait | [ ] | [ ] | [ ] | [ ] | |
| iPad, full-screen landscape | [ ] | [ ] | [ ] | [ ] | |
| iPad, narrow Split View | [ ] | [ ] | [ ] | [ ] | |
| iPad, half-width Split View | [ ] | [ ] | [ ] | [ ] | |
| iPad, representative Stage Manager window | [ ] | [ ] | [ ] | [ ] | |
| Mac, 760 × 520 minimum | [ ] | [ ] | [ ] | [ ] | |
| Mac, 1180 × 780 default | [ ] | [ ] | [ ] | [ ] | |
| Mac, wide window | [ ] | [ ] | [ ] | [ ] | |
| Mac, short but permitted window | [ ] | [ ] | [ ] | [ ] | |

Specific platform expectations:

- Compact iPhone uses four tabs and pushes Library Game Info.
- Regular iPad and Mac use sidebar browsing and Library list/detail.
- Narrow iPad multitasking collapses to compact navigation rather than
  preserving an unusable sidebar.
- Training replaces browsing navigation and keeps the tab bar/sidebar out of
  the focused journey.
- Mac preserves one main product window for browsing, Settings, and focused
  practice.

## Appearance And Accessibility Matrix

Run at least Home, profile unavailable, configuration, one training presentation,
each feedback kind, Progress, Library/Game Info, Import PGN, and Summary through
this matrix.

| Condition | Light | Dark | Required observations | Result/evidence |
| --- | --- | --- | --- | --- |
| System text size | [ ] | [ ] | Hierarchy, accent contrast, disabled controls, board/pieces | |
| XXXL | [ ] | [ ] | Wrapping, metric adaptation, picker adaptation, primary action reachability | |
| Accessibility 3 | [ ] | [ ] | No truncation; sensible vertical alternatives and scroll behavior | |
| Increase Contrast | [ ] | [ ] | Teal text, keypad labels, separators, selection, feedback borders | |
| Reduce Transparency | [ ] | [ ] | Opaque fixture badge and no hierarchy loss | |
| Reduce Motion | [ ] | [ ] | State remains understandable without spatial animation | |
| Contrast + Accessibility 3 | [ ] | [ ] | Combined preferences do not expose hidden clipping or ambiguity | |

Also perform a VoiceOver pass:

| VoiceOver task | iPhone | iPad | Mac | Result/evidence |
| --- | --- | --- | --- | --- |
| Traverse Welcome and profile recovery in reading order | [ ] | [ ] | [ ] | |
| Identify the primary action on Home and empty Progress | [ ] | [ ] | [ ] | |
| Read configuration choices and hear the selected state | [ ] | [ ] | [ ] | |
| Understand board orientation/current exercise without test identifiers | [ ] | [ ] | [ ] | |
| Read scoresheet and active answer state coherently | [ ] | [ ] | [ ] | |
| Understand correct, incorrect, correction, wrong, and illegal states | [ ] | [ ] | [ ] | |
| Navigate Pause, Game Info, Import PGN, and Summary modals | [ ] | [ ] | [ ] | |

## Input, Focus, And Pointer Matrix

| Interaction | iPhone | iPad | Mac | Result/evidence |
| --- | --- | --- | --- | --- |
| Touch targets are comfortable and do not overlap | [ ] | [ ] | N/A | |
| App keypad exposes meaningful spoken shortcut names | [ ] | [ ] | [ ] | |
| Typed SAN entry has visible focus and accepts fixture input | N/A | [ ] | [ ] | |
| Full Keyboard Access reaches controls in logical order | [ ] | [ ] | [ ] | |
| Escape pauses/resumes focused practice | N/A | Optional | [ ] | |
| Shift-Command-P starts Start Practice | N/A | Optional | [ ] | |
| Command-1 through Command-5 navigate Mac destinations | N/A | N/A | [ ] | |
| Shift-Command-I is disabled for starter access and opens working Import PGN after unlock | N/A | Optional | [ ] | |
| Command-Comma selects Settings in the Mac main window | N/A | N/A | [ ] | |
| Sidebar rows and custom rows show focus/selection/hover feedback | N/A | [ ] | [ ] | |
| Pointer targets and contextual sheets behave natively | N/A | [ ] | [ ] | |

Physical-keyboard **connection detection** is outside this design gate. This
review approves entry placement, focus, and visible keyboard behavior only.

## Per-Screen Acceptance Questions

For every applicable scenario, answer yes to all of the following:

- Is the purpose understandable without knowing the implementation plan?
- Is there one clear primary task or action?
- Are secondary actions progressively disclosed through native placement?
- Does the screen avoid crowded button grids and browser-dashboard styling?
- Is fixture-only behavior disclosed without overwhelming the product copy?
- Does the layout remain coherent at its tested size and text setting?
- Are state and selection understandable without color alone?
- Do VoiceOver, focus, and pointer order follow the visual hierarchy?
- Does navigation preserve the user’s place when opening contextual information?
- On Training, are the square board, prompt, active answer/move control, and
  primary response action reachable together or through an obvious adaptive
  alternative?

## Evidence And Issue Recording

Store disposable captures under the ignored `.build/design-review` directory.
Use a predictable name:

```text
<platform>-<size>-<scenario>-<appearance>-<type-size>.png
```

For every Issue cell, record:

- exact scenario raw identifier
- platform, device/window size, orientation, and OS
- appearance and accessibility settings
- screenshot or recording path
- expected result and observed problem
- whether the issue blocks sign-off or is a later polish item

## Sign-Off Record

Complete this section only after every required matrix row is resolved.

| Field | Value |
| --- | --- |
| Review build/commit | `0b65ee4` |
| Xcode version | Xcode 26.6 validation baseline; exact owner-review environment not separately recorded |
| iPhone devices and OS | Simulator review; exact destination not separately recorded |
| iPad devices and OS | Simulator review; exact destination not separately recorded |
| Mac hardware and OS | Product owner's Mac; exact hardware record not captured |
| Reviewer | Product owner |
| Review date | August 13, 2026 |
| Open nonblocking polish items | None reported; later visual tweaks remain possible |
| Decision | Approved |

Final approval statement:

> I approve the complete fixture-driven iPhone, iPad, and Mac UI direction,
> navigation, permanent control placement, adaptive behavior, and significant
> states as the design baseline for implementation. I understand that the
> fixture data and transitions do not constitute business or game logic.
