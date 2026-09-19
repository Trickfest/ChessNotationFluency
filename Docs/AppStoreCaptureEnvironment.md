# App Store Capture Environment

Status: Complete on September 19, 2026 for version `1.0 (2)`.

This checkpoint prepares the disposable, controlled state needed for the
approved screenshot and App Preview storyboard. It does not capture final raw
media, modify the shipping app, or use the owner's ordinary profile.

## Clean Simulator Boundary

All existing CoreSimulator device contents were erased before preparation with
`xcrun simctl shutdown all` followed by `xcrun simctl erase all`. Simulator
definitions and installed runtimes were retained. Two dedicated iOS 27.0
capture devices were then created:

- `CNF Capture iPhone 18 Pro Max`
  (`C5965A10-57C6-44AB-8BF7-BBFF08332380`)
- `CNF Capture iPad Pro 13-inch`
  (`5A4464C8-9CF0-4E12-B7A0-F39A18B16E76`)

Both are configured for Dark Mode, English (U.S.), `en_US`, default text size,
standard contrast, Reduce Motion off, and Reduce Transparency off. Their
simulated status bars use 9:41, full network indicators, and 100% battery.

The iPhone is ready in portrait. Set the iPad to landscape interactively before
raw capture; changing the simulator framebuffer size is not an orientation
control and was deliberately not used as a substitute.

## Source-Identical Release Products

The application was built from the frozen shipping source boundary documented
in `Docs/AppStoreCaptureBaseline.md`. The generated products are ignored local
artifacts:

```text
.build/app-store-media-1.0-build2/build/ios/Build/Products/Release-iphonesimulator/ChessNotationFluency.app
.build/app-store-media-1.0-build2/build/macos/Build/Products/Release/ChessNotationFluency.app
```

Both report `Chess Notation Fluency` version `1.0 (2)` and bundle identifier
`com.trickfest.ChessNotationFluency`. Their executable SHA-256 values are:

- iOS Simulator Release:
  `9cafe82a1532ffac675f9b23da2274f5c96feba0fb0a93459f49575108fd3aaa`
- macOS Release:
  `8dfc45464ea6979c6244ab19a828f03d76b7d333b61d4e1e7d207f10c577399e`

Neither product contains a `.storekit` file or
`DevelopmentBuildIdentity.plist`. Visual preflight also confirmed the normal
customer interface with no development timestamp, fixture label, XCTest UI, or
design-fixture brush.

## Controlled Practice Profile

An ignored local generator used the production `ChessNotationFluencyCore`, the
real starter catalog, and the real training state machine to create a stable
profile containing:

1. one perfect three-round Mixed session;
2. one Board-to-SAN session with one intentionally malformed `Qa9` answer,
   followed by the correct answer; and
3. one SAN-to-Board session with one revealed move.

The resulting profile contains 12 exercises and three recent sessions. Its
visible summary is 83% first try, 92% answered, a 4.0-second median, and one
Malformed SAN mistake. Stable September 18, 2026 timestamps keep the capture
data reproducible without using real history.

The remembered practice configuration is exactly the approved preview setup:

- `Mixed`
- `Black`
- `Type`
- `Middlegame`
- `3 rounds`

The canonical ignored profile is:

```text
.build/app-store-media-1.0-build2/manifests/state-snapshots/Profile.json
```

Its SHA-256 is
`e8bc814404fc580cc0e249a1b8d01cfee0fbc4f4f8386a27c2ee4f9976c4de12`.
Platform-specific copies of this profile and the corresponding preferences are
preserved under `manifests/state-snapshots/{iphone,ipad,macos}/`.

## Profile Isolation

The generated profile was copied only into the two disposable simulator
containers and a dedicated generated Mac capture application. The Mac capture
copy is located at:

```text
.build/app-store-media-1.0-build2/capture-apps/Chess Notation Fluency Capture.app
```

It uses the local-only bundle identifier
`com.trickfest.ChessNotationFluency.capture` and an ad-hoc signature containing
App Sandbox plus read-only user-selected-file access, but no iCloud entitlement.
Its container is therefore separate from the installed candidate and cannot
read or overwrite the owner's production iCloud profile.

The Mac preflight showed the same remembered configuration, summary metrics,
practice breakdown, mistake pattern, and three recent sessions as the two
simulators. Settings reported version `1.0 (2)` and local storage waiting for
iCloud, as expected for the intentionally iCloud-free capture copy.

## Storyboard Readiness

The prepared state supports the first four screenshot stories and the preview
setup:

- Watch & Write and Read & Play use real Starter Game 1 behavior.
- Configure Practice opens with the exact approved five-part configuration.
- Progress is populated with controlled, credible, non-perfect data.
- The three-round Mixed preview can be staged from the same starter content.

The final two stories intentionally remain capture-time conditions:

- Full Game Library must be captured only after StoreKit reports the genuine
  purchased entitlement and the Library visibly reports 5,000 games.
- PGN Import must be captured in that same genuinely entitled environment with
  the neutral sample from `Docs/AppStoreVisualStoryboard.md` pasted but not
  imported.

The source-identical Release simulator build contains no StoreKit test
configuration. No entitlement flag, debug bypass, fixture state, or fake
purchase was added merely to produce marketing media. Use the accepted
TestFlight candidate or another genuine StoreKit-enabled capture environment
for screenshots 5 and 6.

## Restoration And Preservation

Before returning a platform to the controlled baseline, terminate its capture
app, restore both `Profile.json` and `Preferences.plist` from that platform's
ignored `manifests/state-snapshots/` directory, and relaunch. Preserve the
canonical profile hash above. Raw screenshots and recordings must still follow
the append-only and checksum rules in `Docs/AppStoreMediaWorkspace.md`.

Preflight images are stored under the ignored
`manifests/preflight/` directory. They are evidence of readiness, not final App
Store assets, and must not be copied into `raw/` or entered in the asset
manifest.

## Step Result

The controlled capture environment and data are ready. No application source,
Xcode project setting, package dependency, production entitlement, or shipped
resource changed. The next step is to stage each approved screen, record the
append-only raw screenshot and App Preview sources, and enter their checksums in
the asset manifest.
