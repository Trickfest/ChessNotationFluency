# Step 27 Release Checklist

Status: Complete on September 10, 2026.

Historical boundary: this checklist records the state when Step 27 closed.
Subsequent build uploads, TestFlight work, OS 27/Xcode 27 compatibility, and
the build 2 candidate are tracked in
`Docs/Step28AppStoreCandidateChecklist.md`.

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
- Current United States price: `$4.99`

The name, version, build, and identifiers are now consistent across the Xcode
project, application code, UI automation, and local StoreKit configuration.
The local StoreKit price matches the current `$4.99` production-price decision.
This replaces the `$1.99` price recorded when Step 27 was completed on September
10, 2026.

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

## 6. Configure The Production Full Game Library Purchase

Status: Complete in App Store Connect on September 9, 2026, including the
separately confirmed irreversible Family Sharing activation.

- Type: non-consumable
- Reference name and English (U.S.) display name: `Full Game Library`
- Product identifier:
  `com.trickfest.ChessNotationFluency.fullGameLibrary`
- In-App Purchase Apple ID: `6810321392`
- App Store Connect status: Prepare for Submission
- Base country or region: United States (USD)
- United States price: `$4.99`
- Availability: all 175 currently available countries or regions, with future
  countries or regions included automatically
- English (U.S.) description:
  `Unlock thousands of curated games for offline practice.`
- Tax category: match the parent app
- Family Sharing: enabled after explicit confirmation; App Store Connect now
  states that the purchase can be shared by everyone in a family group
- Review screenshot: the accepted 1280-by-800 Mac Settings view clearly shows
  the two-game starter state and the original `$1.99` unlock action; replace this
  review image with a current `$4.99` capture before submitting the purchase
  for review
- Review notes explain the one-time unlock, the 5,000-game offline catalog,
  paid PGN import, the Settings purchase route, and the functional two-game
  starter experience

The product belongs to the single universal Chess Notation Fluency app record,
so this one identifier and entitlement cover the record's iOS/iPadOS and macOS
platforms. App Store Connect has no separate platform switch for this app-level
in-app purchase. The record is saved, but it has not been added for review or
submitted; Apple requires this first non-consumable to accompany a new app
version.

The irreversible Family Sharing action was confirmed by the user immediately
before activation. The initial page view briefly retained stale `Turn On` copy;
a full reload confirmed the persisted enabled state. A United States Sandbox
Test Family was created on September 9, 2026 with dedicated `CNF Owner`
(organizer) and `CNF Family` (member) test accounts; purchase sharing is enabled
for both. Their credentials are intentionally not stored in this repository.
On September 10, 2026, hands-on physical-device validation confirmed the
organizer's Sandbox purchase on iPhone and a Family Sharing restore by the
family account on iPad. The restored entitlement unlocked all 5,000 games.

Revocation/loss validation was also exercised on September 10. The family
account was changed to Not Sharing in App Store Connect, and the physical iPad
confirmed that account offered `Start Sharing Purchases`. After sign-out,
sign-in, and app relaunch checks, Apple Sandbox nevertheless continued to
return a verified current transaction with family-shared ownership and no
revocation. The app now treats StoreKit's current entitlements as the sole
steady-state access authority; Restore Purchases only adds a short bounded
current-entitlement retry after `AppStore.sync()`. Consequently, a revocation
will return the app to the starter catalog as soon as StoreKit stops reporting
the entitlement. The user accepted the unpropagated Sandbox result as a
nonblocking test-environment limitation rather than requiring destructive
family removal and recreation.

The shared Xcode Run scheme now leaves StoreKit Configuration set to `None`, so
ordinary physical-device runs reach Apple's Sandbox rather than Xcode's local
StoreKit simulation. `FullGameLibrary.storekit` remains in the project for
explicit local StoreKit testing. The confirmation dialog's environment label is
a useful guardrail: `[Environment: Xcode]` indicates local simulation and is not
valid evidence for Sandbox Family Sharing.

## 7. Produce, Inspect, Install, And Test Release Archives

Status: Complete on September 10, 2026.

- Xcode produced signed Release archives for the generic iOS and macOS
  destinations. Both archive actions completed Xcode's built-in store
  validation step and ended with `ARCHIVE SUCCEEDED`.
- Direct inspection confirmed `Chess Notation Fluency` version `1.0 (1)`, the
  expected bundle identifier, arm64 iOS support for iPhone and iPad, a universal
  Apple-silicon/Intel Mac binary, valid signatures, correct embedded-framework
  layout, and the complete 5,000-game catalog.
- iPhone and iPad retain the private iCloud document entitlement. Mac retains
  the same private container plus App Sandbox and read-only user-selected file
  access. Local App Store Connect exports succeeded with the Production iCloud
  environment on both platforms.
- The App Store Connect exports contain no StoreKit test configuration,
  development-build identity, or Debug design fixture. Their app identity,
  Release-only resources, signatures, entitlements, and 5,000-game catalog all
  passed direct packaged-artifact assertions.
- Xcode Organizer generated aggregate privacy reports for both archives. Their
  empty report content is consistent with the packaged manifests' declarations
  of no tracking and no collected data; direct manifest inspection also
  confirmed the app-only UserDefaults reason `CA92.1`.
- A local development export of the exact iOS archive installed and launched on
  the physical iPhone and iPad. The user confirmed the 5,000-game entitlement,
  completed a practice session on each device, verified About shows `1.0 (1)`,
  and confirmed the development timestamp and design brush are absent.
- The archived and locally exported Mac Release app launched successfully. A
  direct smoke check covered Home, Library, Settings, version `1.0 (1)`, and
  starting and safely ending a practice session with no unanswered move saved.

Ignored local evidence is retained under
`.build/xcode-step27-final-archives-2026-09-10/`, including both archives,
local development and App Store Connect exports, packaging logs, distribution
summaries, and the two generated privacy-report PDFs.

No build was uploaded, added to TestFlight, attached for review, or submitted.
Apple's server-side validation and upload remain explicit Step 28 actions.

## Completion

Step 27 is complete. The version 1 source, account configuration, purchase,
Family Sharing behavior, public policy/support surface, signed archives, local
distribution exports, and installed archived applications have all reached the
agreed release-preparation gate. Step 28 is the next milestone.
