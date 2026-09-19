# App Store Capture Baseline

Status: Complete on September 19, 2026.

This checkpoint fixes the source, binary, presentation, and environment boundary
for the version 1.0 App Store media package. It precedes creation of disposable
capture data or any screenshot and App Preview recording.

## Candidate Identity

- Shipping product source revision: `aaf14aa` (`Validate signed build 2
  archives`).
- Approved product-page and visual-plan revision: `5c5e2b8` (`Approve App Store
  copy and visual storyboard`).
- No application source, project, package, or validation-script path changed
  between `aaf14aa` and `5c5e2b8`; the intervening commits record candidate
  processing, owner sign-off, and approved product-page documentation only.
- App identity: `Chess Notation Fluency`, version `1.0 (2)`, bundle identifier
  `com.trickfest.ChessNotationFluency`.

The signed archives remain under the ignored local evidence directory
`.build/xcode-step28-build2-final-archives-2026-09-17/`. Their creation times
are September 17, 2026 at 6:36:24 PM CST for iOS/iPadOS and 6:36:57 PM CST for
macOS.

Final local-export SHA-256 values were rechecked at this checkpoint:

- iOS/iPadOS IPA:
  `552056984067ab408276a6cc4da799faf817f5e30c43abc8570a01d8ca517f82`
- macOS PKG:
  `e6093d60e9d825fefec672cdbf7b2885d13256d3cdd5f1db2af1df16808ede13`

These are the same binaries already uploaded, processed in App Store Connect,
installed through TestFlight, and accepted by the owner on September 18.

## Release Presentation Check

The installed TestFlight Mac app at `/Applications/ChessNotationFluency.app`
was launched and inspected directly on September 19. It has an App Store
receipt and reports version `1.0 (2)` in Settings. The customer-facing Home and
Settings screens showed:

- normal live product content and the current full-library entitlement;
- no development timestamp;
- no design-fixture paintbrush or fixture label;
- no StoreKit testing dialog; and
- no XCTest or other automation presentation.

The signed archive inspection remains governed by the precise Release assertion
in `Scripts/validate.sh`: neither `Design fixture using sample data` nor
`paintbrush.pointed` may occur in a Release executable. Both accepted build 2
archives passed that assertion. Other internal fixture-related strings are not
the public marker and are not treated as a failure when the release path is
unreachable and the forbidden presentation is absent.

## Capture Environment

The Mac baseline was verified with:

- Dark Mode;
- English (U.S.) language and locale;
- normal motion, with no Reduce Motion override; and
- the default-sized customer interface.

No physical iPhone or iPad was connected during this documentation checkpoint,
so their installed apps were not falsely reported as freshly interrogated. The
owner's September 18 hands-on TestFlight review remains the accepted evidence
that build 2 is installed and approved on both devices. Before their raw media
are recorded, the capture setup must freshly confirm build `1.0 (2)`, Dark
Mode, English (U.S.), default text size, standard contrast, and Reduce Motion
off on each device.

The currently installed Mac profile contains ordinary owner data and therefore
must not be used for final media. The disposable marketing profile specified in
`Docs/AppStoreVisualStoryboard.md` remains the required capture-data source.

## Step Result

The candidate is frozen and suitable for controlled media preparation. No app
code, build setting, entitlement, StoreKit configuration, or shipped resource
changed during this step. The next action is to create the isolated media
workspace and preservation structure before generating capture data.
