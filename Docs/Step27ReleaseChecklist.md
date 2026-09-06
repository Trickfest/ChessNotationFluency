# Step 27 Release Checklist

Status: In progress as of September 6, 2026.

Step 27 prepares the version 1 release but does not upload a build, start
TestFlight, submit the app for review, publish the private repository, or create
a release tag. Those remain separately authorized Step 28 actions.

## 1. Close Step 26

Status: Complete. The accepted device and workflow matrix is recorded in
`Docs/Step26DeviceWorkflowChecklist.md`.

## 2. Lock The Release Identity

Status: Complete in source on September 6, 2026.

- App name: `Chess Notation Fluency`
- Marketing version: `1.0`
- Initial build number: `1`
- App bundle identifier: `com.trickfest.ChessNotationFluency`
- Customer-facing purchase name: `Full Game Library`
- Purchase type: non-consumable
- Purchase identifier:
  `com.trickfest.ChessNotationFluency.fullGameLibrary`
- Agreed United States price: `$1.99`

The name, version, build, and identifiers are now consistent across the Xcode
project, application code, UI automation, and local StoreKit configuration.
The `$1.99` local StoreKit price matches the accepted production-price decision;
the real storefront price point is configured later in App Store Connect.

App Store Connect remains the definitive account-side check that the name and
build number can be registered. If build `1` has already been uploaded under
version `1.0`, use the next available build number without changing the
customer-facing version. No upload or App Store Connect mutation is part of
this source checkpoint.

Focused validation passed on September 6, 2026:

- the Xcode project parsed successfully and Release build settings resolved to
  version `1.0`, build `1`, and bundle identifier
  `com.trickfest.ChessNotationFluency`
- the focused iPhone UI test passed and verified that About displays `1.0 (1)`
- universal iOS Simulator and arm64 Mac Release builds succeeded
- both built Release application property lists contain the agreed display
  name, version, build, and bundle identifier

The focused UI result bundle is:

- `.build/xcode-step27-release-identity/Logs/Test/Test-ChessNotationFluency-2026.09.06_07-48-55--0500.xcresult`

## 3. Configure The Universal App Store Record

Status: Complete in App Store Connect on September 6, 2026.

- App Store name: `Chess Notation Fluency`
- Apple ID: `6809233054`
- Primary language: English (U.S.)
- SKU: `com.trickfest.ChessNotationFluency`
- Bundle identifier: `com.trickfest.ChessNotationFluency`
- Platforms in the single app record: iOS and macOS
- Initial platform versions: `1.0` for iOS and `1.0` for macOS
- Initial platform status: Prepare for Submission
- User access: all App Store Connect users have access

The iOS platform covers both iPhone and iPad. The separate macOS platform is
part of the same App Store Connect record and shares the Apple ID, SKU, and
bundle identifier, establishing the required universal-purchase structure.
There is no separate Chess Notation Fluency Mac app record. App Store Connect
accepted the exact release name.

This checkpoint created only the app record. It did not upload a build,
configure the production non-consumable or its price, enable Family Sharing,
start TestFlight, add the app for review, or submit anything to App Review.

## Remaining Work

- Configure Mac App Sandbox, signing, iCloud, and user-selected PGN access.
- Complete the privacy-manifest audit and public privacy/support pages.
- Configure and validate the production non-consumable.
- Obtain explicit authorization before irreversibly enabling Family Sharing,
  then validate it with a Sandbox Test Family.
- Produce, inspect, install, and test the iOS/iPadOS and Mac Release archives.
- Record the completed release evidence and leave both repositories clean and
  synchronized.
