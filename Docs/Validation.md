# Validation

## Required Local Gate

Run from the repository root:

```sh
Scripts/validate.sh
```

Optional environment overrides select different installed simulators:

```sh
IOS_SIMULATOR_NAME='iPhone 17 Pro' \
COMPACT_IOS_SIMULATOR_NAME='iPhone 17e' \
IPADOS_SIMULATOR_NAME='iPad Pro 13-inch (M5)' \
Scripts/validate.sh
```

The script performs:

- iPhone unit and UI tests
- compact-iPhone portrait and landscape training-layout UI tests
- representative iPad training-presentation plus portrait and landscape UI tests
- Mac unit tests while building the Mac application
- embedded `ChessNotationFluencyCore` framework checks for iOS and macOS
- a Mac runtime-search-path check for the embedded framework
- generated Icon Composer resources and bundle declarations for iPhone, iPad,
  and Mac

All generated output stays under ignored `.build/xcode-validation`.
The Mac test build disables code signing so this source-validation gate does not
depend on interactive access to a developer certificate. Distribution signing
and release-candidate validation remain separate release checks.

The final Steps 5 and 6 candidate passed this complete gate on August 13, 2026,
using the default iPhone 17 Pro, iPhone 17e, iPad Pro 13-inch (M5), and arm64
Mac destinations. The run included 15 large-iPhone UI tests, two compact-iPhone
geometry tests, three iPad presentation/geometry tests, Mac and iPhone unit
tests, and every framework-layout/runpath check listed above.

## Direct-Launch And Design-State Checks

After the gate, resolve the available simulator identifiers with:

```sh
xcrun simctl list devices available
```

Install and launch the iPhone product:

```sh
xcrun simctl boot <iPhone-UDID>
xcrun simctl bootstatus <iPhone-UDID> -b
xcrun simctl install <iPhone-UDID> \
  .build/xcode-validation/iphone/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app
xcrun simctl launch <iPhone-UDID> com.trickfest.ChessNotationFluency
```

Install and launch the iPad product:

```sh
xcrun simctl boot <iPad-UDID>
xcrun simctl bootstatus <iPad-UDID> -b
xcrun simctl install <iPad-UDID> \
  .build/xcode-validation/ipad/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app
xcrun simctl launch <iPad-UDID> com.trickfest.ChessNotationFluency
```

Launch the Mac product:

```sh
open -n \
  .build/xcode-validation/macos/Build/Products/Debug/ChessNotationFluency.app
```

The default launch opens the sample profile's Home screen. Every fixture is
available through the paintbrush design browser or the Debug launch contract:

```text
-designState <raw-identifier>
-designColorScheme system|light|dark
-designDynamicType xxxlarge|xxxl|accessibility3
-designContrastIncreased
-designReduceTransparency
-designReduceMotion
```

See `DesignSystem.md` for the exact 35-state catalog. These compatibility
arguments also remain available:

- `-prototypeOnboarding`
- `-prototypePractice`
- `-prototypeTraining`
- `-prototypeSummary`

For example, launch the focused training fixture on an iPhone simulator with:

```sh
xcrun simctl launch --terminate-running-process <iPhone-UDID> \
  com.trickfest.ChessNotationFluency -prototypeTraining
```

Confirm the default Home screen can start Quick Practice in one action. Follow
`DesignReview.md` for the baseline journey, full scenario inventory, adaptive
layout matrix, appearance/accessibility review, and sign-off record.

These are visual fixtures. Do not interpret their fixed statistics, prefilled
answer, game metadata, or button transitions as proof of scoring, SAN grading,
PGN loading, persistence, iCloud access, or physical-keyboard detection.

The Steps 5 and 6 review candidate is automatically exercised on a large iPhone,
a compact iPhone in portrait and landscape, and a representative full-screen
iPad in portrait and landscape. Representative Mac default and minimum windows,
Light/Dark presentations, and fixture appearance presets were also inspected
during implementation. Automation and implementation inspection do not replace
the hands-on iPad multitasking, full Mac resize, real system accessibility,
VoiceOver, focus, pointer, and final aesthetic review required by Step 7.

## Application Icon Checks

The required gate compiles the shared
`ChessNotationFluencyApp/AppIcon.icon` document and checks these representative
outputs:

- iPhone: `AppIcon60x60@2x.png` and primary icon name `AppIcon`
- iPad: `AppIcon76x76@2x~ipad.png` and primary icon name `AppIcon`
- Mac: `AppIcon.icns`, `Assets.car`, and bundle icon name `AppIcon`

Those checks prove that the icon is attached to each built application bundle.
They do not replace a visual inspection of the installed icon at small sizes or
in the system's Default, Dark, Clear, and Tinted appearances.

The Phase 2, Step 3 baseline passed its scaffold gate on August 11, 2026, using
Xcode 26.6, iOS 26.5 simulators, and an arm64 Mac running macOS 26.5.2. Current
Phase 3 validation evidence is recorded in the implementation-plan status.

## Repository And Remote Integrity

Before publication or handoff, also run:

```sh
git diff --check
git status --short --branch
git remote -v
git rev-parse HEAD
git rev-parse origin/main
gh repo view Trickfest/ChessNotationFluency \
  --json nameWithOwner,visibility,url,defaultBranchRef
```

The baseline is valid when:

- `origin` is `git@github.com:Trickfest/ChessNotationFluency.git`
- GitHub reports `PRIVATE` visibility
- the default branch is `main`
- local `HEAD` equals `origin/main`
- the worktree is clean
