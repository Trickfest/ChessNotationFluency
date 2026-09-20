# App Store Visual Storyboard

Status: Owner-approved and complete on September 19, 2026. All 18 screenshots
and three App Previews were captured, finished, inspected, owner-approved, and
uploaded. App Store Connect accepted one preview and six screenshots for each
of iPhone, iPad, and Mac.

This document defines the English (U.S.) visual package for version 1.0. It
turns the approved product positioning and copy in
`Docs/AppStoreProductPageCopy.md` into a reproducible capture and editing plan.

## Creative Direction

The product page should look like a serious, focused learning tool rather than
a mobile game.

- Make iPhone portrait the visual centerpiece. It is the clearest expression
  of the app's quick-practice purpose and is likely to reach the largest
  audience.
- Provide native iPad landscape and Mac landscape adaptations rather than
  stretching or reusing iPhone artwork.
- Use the app's Dark Mode palette: near-black background, white type, and the
  existing cyan/teal accent. Do not introduce a second marketing color system.
- Lead with real application UI. Use a restrained caption area, not large
  illustrations, device mockups, stock photography, or decorative chess art.
- Use one short headline per screenshot. Avoid body copy except for the paid-
  feature disclosure on the final two images.
- Keep the board, prompt, and response method legible. Marketing copy must not
  obscure an active square, SAN prompt, answer field, or primary action.
- Use English (U.S.) throughout this first package.

## Planned Asset Set

Produce one App Preview and six screenshots for each platform presentation:

| Platform | Orientation | App Preview | Screenshots |
| --- | --- | ---: | ---: |
| iPhone | Portrait | 1 | 6 |
| iPad | Landscape | 1 | 6 |
| Mac | Landscape | 1 | 6 |

Apple permits up to three previews and ten screenshots per supported device
size. One cohesive preview and six purposeful screenshots are enough for the
version 1 story. More assets would add repetition rather than explain another
important capability.

The preview appears before the screenshots on the product page. If video does
not autoplay, its poster frame must still communicate the core Watch & Write
experience. The first three screenshots must also make sense without the
preview because screenshots can appear in search and other App Store contexts.

## Screenshot Story

Use the same six-message sequence on all three platforms. Adapt the underlying
UI composition to the platform, but do not change the claim or reorder the
story.

### 1. Watch & Write Hero

**Headline:** `See the move. Write the notation.`

**App state:** An active Board-to-SAN exercise in the middlegame immediately
after the source move has appeared. Show the board, cumulative move strip,
answer field, and canonical SAN keypad on iPhone and iPad. On Mac, show the
keyboard-first answer field; use the optional app keypad only if the final
composition is materially clearer.

**Purpose:** Explain the app's strongest visual interaction in one glance. This
is the first screenshot and the App Preview poster-frame concept.

**Content boundary:** Use Starter Game 1. This experience is available without
purchase, so it needs no paid-feature disclosure.

### 2. Read & Play

**Headline:** `Read the notation. Play the move.`

**App state:** An active SAN-to-Board exercise before the learner moves. Keep
the SAN instruction, board, and cumulative move strip visible. Choose a
position with an immediately readable piece move rather than a visually subtle
pawn move.

**Purpose:** Establish that the app trains both directions, not merely notation
entry.

**Content boundary:** Use Starter Game 1. No paid-feature disclosure.

### 3. Configure Practice

**Headline:** `One skill—or both. Practice your way.`

**App state:** The Practice screen with `Mixed` selected and all five choices
visible: direction, perspective, answer method, starting phase, and length.
Use `Black`, `Type`, `Middlegame`, and `3 rounds` to match the preview setup.

**Purpose:** Show meaningful control without turning the product page into a
feature checklist.

**Content boundary:** Every displayed practice choice works with the starter
catalog. No paid-feature disclosure.

### 4. Progress

**Headline:** `See accuracy, speed, and mistake patterns.`

**App state:** Populated Progress with the headline metrics and enough of the
practice, notation-feature, mistake-pattern, or recent-session content to make
the depth credible. Do not show an empty state or fixture labels.

**Purpose:** Show that short sessions accumulate into useful learning history.

**Content boundary:** Progress is free. No paid-feature disclosure.

### 5. Full Game Library

**Headline:** `Practice with 5,000 real games.`

**Disclosure:** `Optional Full Game Library purchase`

**App state:** The unlocked Library in the `All` or `Included` scope with the
5,000-game count visible. On iPad and Mac, show the list-and-detail layout with
an anonymized bundled game selected. On iPhone, favor a legible list view; use
Game Info only if it communicates the catalog breadth more clearly.

**Purpose:** Explain the value of the one-time expansion without implying that
the base app is nonfunctional.

**Content boundary:** Do not show a numeric price. Do not expose private source
identifiers or player usernames.

### 6. Personal PGN Import

**Headline:** `Bring your own PGN games.`

**Disclosure:** `Included with the optional Full Game Library purchase`

**App state:** The Import PGN sheet with a short neutral sample game in the
fixed-size, scrollable text field and the Import action visible. Use generic
metadata such as `Personal Game`, `White`, and `Black`; do not show a personal
username, real URL, or another chess service's branding.

**Purpose:** Finish with the most personal advanced feature and make its paid
boundary explicit.

## App Preview Storyboard

Create one approximately 25-second preview per platform. Use the same narrative
and platform-native footage rather than resizing one recording three ways.

The source session is Starter Game 1 (`Italian Game: Giuoco Pianissimo`) with:

- mode: `Mixed`
- perspective: `Black`
- answer method: `Type`
- starting phase: `Middlegame`
- length: `3 rounds`

Black perspective is intentional. In Mixed practice, White's move is presented
first as Watch & Write, followed by Black's Read & Play exercise. That makes the
video demonstrate both defining translations in the desired order.

Prepare the session through Library > Included > Game 1 > Customize. Complete
the first two rounds before recording so the captured final round can lead
truthfully into the real session summary.

| Time | Footage | On-screen marketing copy |
| --- | --- | --- |
| 0.0-2.5s | Final-round middlegame board; White's source move begins | `Learn SAN through real games.` |
| 2.5-8.5s | The move completes; enter its canonical SAN and submit | `Watch the move. Write the notation.` |
| 8.5-10.5s | Brief real `Correct` cue and automatic transition | None |
| 10.5-16.5s | Read Black's SAN prompt and make the move on the board | `Read the notation. Play the move.` |
| 16.5-18.5s | Brief real `Correct` cue and session completion | None |
| 18.5-25.0s | Real session summary with its saved metrics | `Build fluency one short session at a time.` |

Use simple cuts or short dissolves only. Do not speed up move animation, shorten
the actual Correct dwell, fake a gesture, or imply a capability that the app
does not contain. Small touch indicators may be added on iPhone and iPad if the
interaction is otherwise unclear.

### Platform Adaptation

- **iPhone:** Primary preview. Use the app-owned SAN keypad and keep the board,
  response controls, and captions readable in portrait.
- **iPad:** Use the native landscape stage with the board and response controls
  side by side. Use the app-owned SAN keypad.
- **Mac:** Use the native keyboard-first entry surface and pointer-driven board
  interaction. Keep the complete app window inside the 16:9 preview frame; do
  not show the desktop, Dock, unrelated windows, or menu-bar notifications.

The preview needs no narration or music. App Previews autoplay muted, and the
app's interaction is clear with concise on-screen copy. If the export workflow
requires an audio track, use silent two-channel AAC rather than adding generic
music.

### Poster Frame

Select a frame near five seconds that clearly contains:

- the middlegame board,
- the completed source move,
- the SAN answer surface, and
- `Watch the move. Write the notation.`

Verify the poster independently because it represents the preview whenever
autoplay is disabled.

## Reproducible Capture Data

Use controlled marketing data rather than the owner's ordinary practice
profile.

### Training And Configuration

- Use bundled Starter Game 1 for the preview and the first three screenshots.
- Use the exact Mixed/Black/Type/Middlegame/3-round configuration above.
- For Screenshot 1, pause on the Watch & Write response state after the move.
- For Screenshot 2, pause on the following Read & Play prompt before moving.
- Capture the Practice screen before starting the same session for Screenshot
  3.

### Progress

Create a temporary capture profile with at least three completed short sessions:

1. one Mixed session completed entirely on the first try;
2. one Watch & Write session with one intentional notation error followed by a
   correction; and
3. one Read & Play session with one revealed move.

This produces credible non-perfect metrics, a mistake pattern, and recent
sessions without using the owner's real history. Do not tune the data to an
implausibly perfect result.

### Library And Import

- Unlock the Full Game Library in the capture environment through StoreKit.
- Confirm the Library shows exactly 5,000 bundled games before capture.
- Keep bundled player names anonymized and select a game with a concise opening
  name that fits without truncation.
- Populate the Import sheet with this neutral sample without importing it:

```pgn
[Event "Personal Game"]
[White "White"]
[Black "Black"]
[Result "1-0"]

1. e4 e5 2. Nf3 Nc6 3. Bc4 Bc5 4. c3 Nf6 5. d4 exd4 6. cxd4 Bb4+ 7. Bd2 Bxd2+ 8. Nbxd2 d5 9. exd5 Nxd5 10. O-O O-O 1-0
```

## Capture Environment

Use the accepted version 1.0 build 2 source and Release behavior. No image or
video may show the Debug design-fixture brush, development timestamp, fixture
copy, XCTest UI, or StoreKit test dialogs.

- Capture the App Preview from the installed TestFlight candidate on physical
  iPhone and iPad. Record the Mac candidate directly on Mac.
- Static screenshots may use a source-identical Release simulator build to
  create disposable, controlled profile data. The visible UI must match the
  accepted candidate exactly.
- Use iOS/iPadOS 27 and macOS 27, Dark Mode, default text size, standard
  contrast, Reduce Motion off, and English (U.S.).
- Disable notifications, Focus banners, screen-recording indicators where the
  platform permits, and any unrelated overlays.
- Set simulator status information consistently before static capture. Do not
  edit a physical-device status bar into a false state.
- Do not use the owner's normal practice profile, imported games, usernames,
  URLs, email address, or other private content.

## Technical Capture Matrix

### Screenshots

Use PNG without transparency. Supply the highest-resolution primary set for
each platform and let App Store Connect scale it where Apple supports scaling.

| Target | Capture destination | Orientation | Final artboard |
| --- | --- | --- | --- |
| iPhone | iPhone 18 Pro Max simulator, iOS 27 | Portrait | 1320 x 2868 px |
| iPad | iPad Pro 13-inch (M5) simulator, iPadOS 27 | Landscape | 2752 x 2064 px |
| Mac | Candidate app window on Mac | Landscape, 16:10 | 2880 x 1800 px |

Before editing, verify that App Store Connect still accepts these sizes. Apple
currently accepts multiple 6.9-inch iPhone and 13-inch iPad source resolutions.
The chosen sizes match the planned local capture destinations and the largest
Mac screenshot option.

Apple has published iPhone Duo outer- and inner-display screenshot dimensions,
but App Store Connect does not yet accept those assets. Do not fabricate or
upload a Duo-specific set in this pass. Revisit it when Apple enables the
corresponding upload wells.

### App Previews

| Target | Orientation | Delivery resolution |
| --- | --- | --- |
| iPhone | Portrait | 886 x 1920 px |
| iPad | Landscape | 1600 x 1200 px |
| Mac | Landscape | 1920 x 1080 px |

Export H.264 as `.mp4` or `.mov`, progressive, at no more than 30 frames per
second and approximately 10-12 Mbps. Each file must be 15-30 seconds and no
larger than 500 MB.

## Composition System

### iPhone Portrait

- Reserve roughly the upper 16-18% for the headline.
- Place the unaltered app capture below it on a subtle dark panel with a modest
  corner radius; do not add a photorealistic phone bezel.
- Keep the board and response controls large enough to read at search-result
  scale.

### iPad And Mac Landscape

- Use a left caption rail occupying roughly 20-22% of the width.
- Place the native app capture to the right with its original aspect ratio and
  no perspective distortion.
- For Mac, retain the app's own title bar but exclude the desktop, Dock, and
  unrelated menu bar.

### Shared Typography And Safety

- Use SF Pro or the system sans-serif with a semibold headline.
- Limit headlines to two lines and keep key content inside a generous central
  safe area.
- Keep the disclosure smaller than the headline but comfortably legible.
- Use white or near-white copy with the app's cyan/teal accent for one small
  rule, marker, or keyword—not entire paragraphs.
- Do not add a price, discount, URL, copyright symbol, App Store badge, award,
  review quotation, competing platform logo, or unverifiable claim.

## Quality Gate Before Upload

For every finished image and video:

1. Confirm it matches the accepted build 2 behavior and current UI.
2. Confirm the headline is accurate, legible, and not clipped in the App Store
   product-page preview tool.
3. Confirm the first three assets explain the product without reading the full
   description.
4. Confirm paid catalog or import content carries the approved disclosure and
   no fixed price.
5. Confirm no personal data, usernames, source identifiers, unrelated brands,
   fixture UI, or development indicators are visible.
6. Confirm the board position, SAN text, and depicted move are mutually legal
   and consistent.
7. Confirm screenshots have no alpha channel and exact accepted dimensions.
8. Confirm previews play correctly with sound muted, remain within 15-30
   seconds, and use an intentional poster frame.
9. Preview the final ordering separately for iPhone, iPad, and Mac before any
   App Review submission.

## Completion Record

The owner approved this storyboard on September 19, 2026. The disposable
capture data, three raw App Previews, and 18 raw screenshots were then produced
and preserved in the ignored media workspace. Editing, captioning, export
validation, owner review, and App Store Connect upload are complete. The live
records now contain one accepted preview and six accepted screenshots for each
platform presentation.

## Apple References

- [Upload app previews and screenshots](https://developer.apple.com/help/app-store-connect/manage-app-information/upload-app-previews-and-screenshots)
- [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications)
- [App preview specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/app-preview-specifications)
- [Show more with app previews](https://developer.apple.com/app-store/app-previews/)
- [App Store asset best practices](https://developer.apple.com/app-store/asset-best-practices/)
