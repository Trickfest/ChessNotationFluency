# App Store Capture Environment

This runbook prepares isolated, reproducible data for the
[visual storyboard](AppStoreVisualStoryboard.md). It must not alter the owner's
ordinary profile, production iCloud data, or shipping app behavior.

## Dedicated Capture Devices

Create dedicated disposable iPhone and iPad simulators using installed
runtimes. Resolve their identifiers with `xcrun simctl list devices available`
and record them in the ignored media manifest. Reset only explicitly identified
capture devices; never use an erase-all command.

Use Dark Mode, English (U.S.), `en_US`, default text size, standard contrast,
Reduce Motion off, and Reduce Transparency off. Use a 9:41 status bar, full
network indicators, and 100% battery. Capture iPhone in portrait and iPad in
landscape; set device orientation normally, not by changing framebuffer size.

## Source-Identical Release Products

Build the intended source revision in Release configuration. Record the source
revision, version/build, bundle identifiers, toolchain, and executable checksums
in the ignored media manifest described in
[AppStoreMediaWorkspace.md](AppStoreMediaWorkspace.md).

Verify normal customer UI, shipping catalog resources, and absence of StoreKit
test configurations, `DevelopmentBuildIdentity.plist`, fixture labels,
XCTest UI, and the Debug design browser. A simulator capture product does not
replace validation of the signed distribution candidate.

## Controlled Practice Profile

Generate synthetic history through production `ChessNotationFluencyCore`,
the real starter catalog, and the real training state machine—not real user
history or fabricated UI values. The storyboard baseline uses:

1. One perfect three-round Mixed session.
2. One Board-to-SAN session with malformed `Qa9`, followed by correction.
3. One SAN-to-Board session with a revealed move.

That profile has 12 exercises and three sessions: 83% first try, 92% answered,
a 4.0-second median, and one Malformed SAN mistake. Use fixed synthetic timestamps
and preserve the generated profile plus per-platform preferences in the ignored
`manifests/state-snapshots/` directory.

Remembered preview configuration: Mixed, Black, Type, Middlegame, three rounds.

## Profile Isolation

Install controlled data only in disposable simulator containers or a separately
identified Mac capture app. The local Mac capture copy uses
`com.trickfest.ChessNotationFluency.capture`, an ad-hoc signature, App Sandbox,
and read-only user-selected-file access, without iCloud entitlement.

Inspect that copy's signing, entitlements, and resolved container before copying
data. Never install synthetic profiles in the ordinary application container or
the owner's iCloud location. Capture-app identity changes are local tooling,
not changes to the shipping app.

## StoreKit and Capture Readiness

Starter-game practice, configuration, Progress, and the Mixed preview use
controlled data. Full Game Library screenshots require a genuine StoreKit
entitlement and a visible 5,000-game library. PGN Import uses that same genuinely
entitled environment and the storyboard's neutral sample.

Do not add entitlement flags, Debug bypasses, or fake purchases to make marketing
media. Use an accepted TestFlight candidate or another genuinely StoreKit-enabled
environment for purchase-dependent screens.

## Restoration and Preservation

Before resetting a capture baseline, terminate the capture app and restore its
profile/preferences only inside the validated disposable container. Record and
check the baseline checksums.

Follow the append-only raw-media and checksum rules in
[AppStoreMediaWorkspace.md](AppStoreMediaWorkspace.md). Store preflight images
under ignored `manifests/preflight/`; they are not final raw App Store assets.
Rebuild and re-record identity for each new candidate rather than relying on old
simulator identifiers, executable hashes, or version-specific paths.
