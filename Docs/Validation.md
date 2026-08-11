# Validation

## Required Scaffold Gate

Run from the repository root:

```sh
Scripts/validate.sh
```

Optional environment overrides select different installed simulators:

```sh
IOS_SIMULATOR_NAME='iPhone 17 Pro' \
IPADOS_SIMULATOR_NAME='iPad Pro 13-inch (M5)' \
Scripts/validate.sh
```

The script performs:

- iPhone unit and UI tests
- an iPad application build
- Mac unit tests while building the Mac application
- embedded `ChessNotationFluencyCore` framework checks for iOS and macOS
- a Mac runtime-search-path check for the embedded framework

All generated output stays under ignored `.build/xcode-validation`.

## Direct-Launch Smoke Checks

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

Confirm each platform shows the neutral foundation screen with the product
name, `Application foundation ready`, and the note that interface design begins
in the next phase. This is a launch check, not UI-design approval.

The Phase 2, Step 3 baseline passed the complete gate and these three direct
launch checks on August 11, 2026, using Xcode 26.6, iOS 26.5 simulators, and an
arm64 Mac running macOS 26.5.2.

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
