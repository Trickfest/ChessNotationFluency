# Step 27 Release Checklist

Status: In progress as of September 9, 2026.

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

## 4. Configure Platform Signing, iCloud, And Mac Sandbox Access

Status: Complete in source and the Apple Developer account on September 6,
2026.

- Automatic signing remains enabled for team `LVYMXM9579` and bundle identifier
  `com.trickfest.ChessNotationFluency` on iPhone, iPad, and Mac.
- The existing iPhone/iPad entitlement file remains limited to the private
  `iCloud.com.trickfest.ChessNotationFluency` document container.
- Mac now uses a separate entitlement file containing the same private iCloud
  container plus App Sandbox and read-only access to files the learner chooses.
- Mac does not request broad Downloads, Documents, write, or network access.
  A chosen PGN is read through the existing security-scoped file-picker URL,
  validated, and copied into app-private storage.
- The Apple Developer App ID is explicit, has iCloud and CloudKit support
  enabled, and assigns exactly the expected
  `iCloud.com.trickfest.ChessNotationFluency` container. No portal mutation was
  needed during this audit.

Focused validation passed on September 6, 2026:

- Xcode Release build settings resolve the established entitlement file for
  iPhone/iPad and the sandboxed entitlement file for Mac.
- Development-signed generic iPhone/iPad and arm64 Mac Release builds succeed
  with the expected team provisioning profiles.
- Embedded provisioning profiles identify team `LVYMXM9579`, bundle identifier
  `com.trickfest.ChessNotationFluency`, and the expected iCloud container.
- Compiled DER entitlements preserve iCloud on both products, add App Sandbox
  and read-only user-selected file access only to Mac, and omit those Mac-only
  keys from iPhone/iPad.
- The signed Mac Release app launches, reads its existing iCloud-backed profile
  and full catalog, presents Import PGN, and loads a temporary PGN selected from
  outside its container into the editor. The test did not import the game and
  removed the temporary file afterward.
- All eight focused `ImportedGameLibraryTests` pass. The result bundle is
  `.build/xcode-step27-entitlements-macos-tests/Logs/Test/Test-ChessNotationFluency-2026.09.06_16-41-45--0500.xcresult`.
- `Scripts/validate.sh` now checks the platform entitlement files and Xcode
  routing on every complete local gate.

This checkpoint does not replace the later App Store distribution archive,
export, installation, and validation pass.

## 5. Privacy Audit And Public Website

Status: Complete on September 9, 2026.

- All ten website implementation and maintenance steps are complete in the
  private shared website
  repository at `/Users/markharris/src/marktharris-website`. The responsive
  static site is deployed through Azure Static Web Apps, `www.marktharris.com`
  is the canonical default domain, and the Azure-backed apex preserves deep
  paths while redirecting to `www`.
- Website step 3: source/dependency privacy audit complete September 7, 2026.
  See `Docs/Step27PrivacyAudit.md` for the inventory and App Store
  answers. A missing app-only UserDefaults declaration was corrected with
  `PrivacyInfo.xcprivacy` and reason `CA92.1`. Generic iPhone/iPad and Mac
  unsigned Release builds and packaged-manifest checks passed.
- Approved public privacy and support copy is live. Contact:
  `trickfest@gmail.com`. Canonical paths:
  `https://www.marktharris.com/apps/chess-notation-fluency/privacy/` and
  `https://www.marktharris.com/apps/chess-notation-fluency/support/`.
- The app's About area links directly to both live destinations and retains a
  concise in-app privacy summary. Focused UI validation passed one iPhone case
  and two Mac cases, including the single-window Mac navigation contract.
- App Store Connect records the same Support URL for iOS/iPadOS and macOS. Its
  shared Privacy Policy URL is the canonical public policy above. The approved
  `Data Not Collected` response was published on September 9, 2026.
- The website repository records the complete manual deployment, live
  validation, content rollback, Azure/DNS recovery, privacy-review, and
  future-application procedures. Step 27 item 5 is closed.
- Final distribution-archive privacy reports remain later archive work.

## Remaining Work

- Configure and validate the production non-consumable.
- Obtain explicit authorization before irreversibly enabling Family Sharing,
  then validate it with a Sandbox Test Family.
- Produce, inspect, install, and test the iOS/iPadOS and Mac Release archives.
- Record the completed release evidence and leave both repositories clean and
  synchronized.
