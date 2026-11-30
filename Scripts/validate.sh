#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$REPO_ROOT/ChessNotationFluency.xcodeproj"
SCHEME="ChessNotationFluency"
IPHONE_NAME="${IOS_SIMULATOR_NAME:-iPhone 18 Pro}"
COMPACT_IPHONE_NAME="${COMPACT_IOS_SIMULATOR_NAME:-iPhone 17e}"
IPAD_NAME="${IPADOS_SIMULATOR_NAME:-iPad Pro 13-inch (M5)}"
VALIDATION_ROOT="$REPO_ROOT/.build/xcode-validation"
SHARED_SCHEME="$PROJECT/xcshareddata/xcschemes/$SCHEME.xcscheme"
IOS_ENTITLEMENTS="$REPO_ROOT/ChessNotationFluencyApp/ChessNotationFluency.entitlements"
MACOS_ENTITLEMENTS="$REPO_ROOT/ChessNotationFluencyApp/ChessNotationFluency.macOS.entitlements"

verify_storekit_configuration_removed() {
    local reference_count
    reference_count="$(xmllint --xpath 'count(//StoreKitConfigurationFileReference)' "$SHARED_SCHEME")"
    if [[ "$reference_count" != "0" ]] || grep -Fiq '.storekit' "$PROJECT/project.pbxproj"; then
        echo "The free app must not reference a StoreKit test configuration" >&2
        exit 1
    fi
}

verify_platform_entitlement_sources() {
    local project_file="$PROJECT/project.pbxproj"
    local entitlements

    plutil -lint "$IOS_ENTITLEMENTS" "$MACOS_ENTITLEMENTS" >/dev/null

    for entitlements in "$IOS_ENTITLEMENTS" "$MACOS_ENTITLEMENTS"; do
        test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.icloud-container-identifiers:0' "$entitlements")" = \
            "iCloud.com.trickfest.ChessNotationFluency"
        test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.icloud-services:0' "$entitlements")" = \
            "CloudDocuments"
        test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.developer.ubiquity-container-identifiers:0' "$entitlements")" = \
            "iCloud.com.trickfest.ChessNotationFluency"
    done

    test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$MACOS_ENTITLEMENTS")" = "true"
    test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-only' "$MACOS_ENTITLEMENTS")" = "true"

    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$IOS_ENTITLEMENTS" >/dev/null 2>&1
    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-only' "$IOS_ENTITLEMENTS" >/dev/null 2>&1

    test "$(grep -Fc 'CODE_SIGN_ENTITLEMENTS = ChessNotationFluencyApp/ChessNotationFluency.entitlements;' "$project_file")" -eq 2
    test "$(grep -Fc '"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]" = ChessNotationFluencyApp/ChessNotationFluency.macOS.entitlements;' "$project_file")" -eq 2
}

run_xcodebuild() {
    xcodebuild \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -configuration Debug \
        "$@"
}

run_release_xcodebuild() {
    xcodebuild \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -configuration Release \
        "$@"
}

echo "Verifying the absence of StoreKit configuration references"
verify_storekit_configuration_removed

echo "Verifying platform-specific entitlement sources"
verify_platform_entitlement_sources

if [[ "${SKIP_PRIMARY_IOS:-0}" != "1" ]]; then
    echo "Running iPhone unit and UI tests on $IPHONE_NAME"
    echo "The platform-independent exhaustive catalog audit intentionally skips here and runs once on macOS"
    run_xcodebuild \
        -destination "platform=iOS Simulator,name=$IPHONE_NAME,OS=latest" \
        -derivedDataPath "$VALIDATION_ROOT/iphone" \
        -clonedSourcePackagesDirPath "$VALIDATION_ROOT/iphone/SourcePackages" \
        -skip-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveTrainingPassesSystemAccessibilityAudit \
        -skip-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testSupportingSurfacesPassSystemAccessibilityAudit \
        test

    echo "Running live-training system accessibility audit in a fresh XCTest invocation"
    echo "Isolation avoids stale auditor state after the long primary UI suite"
    run_xcodebuild \
        -destination "platform=iOS Simulator,name=$IPHONE_NAME,OS=latest" \
        -derivedDataPath "$VALIDATION_ROOT/iphone-training-accessibility-audit" \
        -clonedSourcePackagesDirPath "$VALIDATION_ROOT/iphone-training-accessibility-audit/SourcePackages" \
        -parallel-testing-enabled NO \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveTrainingPassesSystemAccessibilityAudit \
        test

    echo "Running supporting-surface system accessibility audit in a fresh XCTest invocation"
    echo "Isolation avoids stale accessibility-auditor state after the long primary UI suite"
    run_xcodebuild \
        -destination "platform=iOS Simulator,name=$IPHONE_NAME,OS=latest" \
        -derivedDataPath "$VALIDATION_ROOT/iphone-accessibility-audit" \
        -clonedSourcePackagesDirPath "$VALIDATION_ROOT/iphone-accessibility-audit/SourcePackages" \
        -parallel-testing-enabled NO \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testSupportingSurfacesPassSystemAccessibilityAudit \
        test
else
    echo "Skipping primary iPhone tests only for a same-revision checkpoint resume"
fi

if [[ "${SKIP_COMPACT_IOS:-0}" != "1" ]]; then
    echo "Running compact iPhone layout UI tests on $COMPACT_IPHONE_NAME"
    run_xcodebuild \
    -destination "platform=iOS Simulator,name=$COMPACT_IPHONE_NAME,OS=latest" \
    -derivedDataPath "$VALIDATION_ROOT/compact-iphone" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/compact-iphone/SourcePackages" \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPortraitTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testLandscapeTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPracticeConfigurationAdaptsDirectionChoicesToAvailableWidth \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testAccessibilityMultipleChoiceAnswersRemainReachable \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveRecoveryControlsAdaptAcrossOrientationsAndAccessibilityText \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testCompactMultipleChoiceKeepsAllFourAnswersVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testCompactTypedStageStaysFixedAcrossCorrectionReplayAndAdvance \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testShortWideTypedCorrectionKeepsAnswerAndRecoveryVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testFixedSANKeypadIsCompleteVisibleAndFiveRowsTall \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testMoveStripRedactsCurrentSANAndRevealsOnlyPlayedMoves \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testTouchOnlyTypedPracticeAlwaysUsesAppKeypadWithoutSoftwareKeyboard \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testAccessibilityLandscapeUsesDedicatedAnswerStageWithoutMovingBoard \
        test
else
    echo "Skipping compact iPhone tests only for a same-revision checkpoint resume"
fi

echo "Running representative iPad UI and layout tests on $IPAD_NAME"
run_xcodebuild \
    -destination "platform=iOS Simulator,name=$IPAD_NAME,OS=latest" \
    -derivedDataPath "$VALIDATION_ROOT/ipad" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/ipad/SourcePackages" \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPrimaryTrainingPresentations \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPortraitTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testLandscapeTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPracticeConfigurationAdaptsDirectionChoicesToAvailableWidth \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveRecoveryControlsAdaptAcrossOrientationsAndAccessibilityText \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testInjectedPhysicalKeyboardStateTogglesKeypadWithoutMovingStageAndPreservesBuffer \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testVisibleKeypadAcceptsHardwareTypingAndRejectsUnsupportedCharacters \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testMoveStripRedactsCurrentSANAndRevealsOnlyPlayedMoves \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testTouchOnlyTypedPracticeAlwaysUsesAppKeypadWithoutSoftwareKeyboard \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testRegularLibraryOpensWithStableReadableColumns \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testFreshProfileImportsAndRetainsPGNWithoutPurchase \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testSettingsShowsIncludedGamesWithoutPurchaseControls \
    test

if [[ "${RUN_MAC_UI_TESTS:-0}" == "1" ]]; then
    echo "Running optional representative macOS fixed-stage UI test"
    run_xcodebuild \
        -destination "platform=macOS,arch=arm64" \
        -derivedDataPath "$VALIDATION_ROOT/macos-ui" \
        -clonedSourcePackagesDirPath "$VALIDATION_ROOT/macos-ui/SourcePackages" \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testMacWideStageUsesPhysicalKeyboardFirstWithoutOverlap \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testVisibleKeypadAcceptsHardwareTypingAndRejectsUnsupportedCharacters \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testRegularLibraryOpensWithStableReadableColumns \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testMacSidebarSettingsStaysInMainWindow \
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testSettingsShowsIncludedGamesWithoutPurchaseControls \
        test
else
    echo "Skipping optional macOS UI automation (set RUN_MAC_UI_TESTS=1 to enable)"
fi

MAC_TEST_SELECTION=(-only-testing:ChessNotationFluencyTests)
if [[ "${SKIP_EXHAUSTIVE_MAC_AUDIT:-0}" == "1" ]]; then
    echo "Running macOS unit tests without the separately verified exhaustive bundled-catalog distractor audit"
    MAC_TEST_SELECTION+=(
        -skip-testing:ChessNotationFluencyTests/SANFeatureAndDistractorTests/testEveryBundledMoveProducesThreeOrFourUniqueChoices
    )
else
    echo "Running macOS unit tests, including the single exhaustive bundled-catalog distractor audit"
fi

run_xcodebuild \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$VALIDATION_ROOT/macos" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/macos/SourcePackages" \
    "${MAC_TEST_SELECTION[@]}" \
    CODE_SIGNING_ALLOWED=NO \
    test

echo "Building the universal iOS Release application"
run_release_xcodebuild \
    -destination "generic/platform=iOS Simulator" \
    -derivedDataPath "$VALIDATION_ROOT/release-ios" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/release-ios/SourcePackages" \
    CODE_SIGNING_ALLOWED=NO \
    build

echo "Building the arm64 macOS Release application"
run_release_xcodebuild \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$VALIDATION_ROOT/release-macos" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/release-macos/SourcePackages" \
    CODE_SIGNING_ALLOWED=NO \
    build

IPHONE_APP="$VALIDATION_ROOT/iphone/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app"
IPAD_APP="$VALIDATION_ROOT/ipad/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app"
MAC_APP="$VALIDATION_ROOT/macos/Build/Products/Debug/ChessNotationFluency.app"
RELEASE_IOS_APP="$VALIDATION_ROOT/release-ios/Build/Products/Release-iphonesimulator/ChessNotationFluency.app"
RELEASE_MAC_APP="$VALIDATION_ROOT/release-macos/Build/Products/Release/ChessNotationFluency.app"

echo "Verifying embedded app-owned frameworks"
test -d "$IPHONE_APP/Frameworks/ChessNotationFluencyCore.framework"
test -d "$IPAD_APP/Frameworks/ChessNotationFluencyCore.framework"
test -d "$MAC_APP/Contents/Frameworks/ChessNotationFluencyCore.framework"

echo "Verifying the shared Icon Composer app icon"
test -f "$IPHONE_APP/AppIcon60x60@2x.png"
test -f "$IPAD_APP/AppIcon76x76@2x~ipad.png"
test -f "$MAC_APP/Contents/Resources/AppIcon.icns"
test -f "$MAC_APP/Contents/Resources/Assets.car"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons:CFBundlePrimaryIcon:CFBundleIconName' "$IPHONE_APP/Info.plist")" = "AppIcon"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIcons~ipad:CFBundlePrimaryIcon:CFBundleIconName' "$IPAD_APP/Info.plist")" = "AppIcon"
test "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconName' "$MAC_APP/Contents/Info.plist")" = "AppIcon"

verify_development_build_identity() {
    local identity_file="$1"
    local generated_at
    local token

    test -f "$identity_file"
    generated_at="$(/usr/libexec/PlistBuddy -c 'Print :generatedAt' "$identity_file")"
    token="$(/usr/libexec/PlistBuddy -c 'Print :token' "$identity_file")"

    [[ "$generated_at" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]]
    [[ "$token" =~ ^[[:xdigit:]]{8}$ ]]
}

echo "Verifying generated development build identities"
verify_development_build_identity "$IPHONE_APP/DevelopmentBuildIdentity.plist"
verify_development_build_identity "$IPAD_APP/DevelopmentBuildIdentity.plist"
verify_development_build_identity "$MAC_APP/Contents/Resources/DevelopmentBuildIdentity.plist"

verify_no_storekit_in_release() {
    local app="$1"
    local executable="$2"
    local linked_libraries

    test -z "$(find "$app" -name '*.storekit' -print -quit)"
    linked_libraries="$(otool -L "$executable")"
    if grep -Fq '/StoreKit.framework/' <<< "$linked_libraries"; then
        echo "The free app links StoreKit: $executable" >&2
        exit 1
    fi
}

echo "Verifying the Mac embedded-framework runpath"
otool -l "$MAC_APP/Contents/MacOS/ChessNotationFluency.debug.dylib" \
    | grep -Fq "path @executable_path/../Frameworks"

echo "Verifying Release resources and Debug-only fixture exclusion"
test -d "$RELEASE_IOS_APP/Frameworks/ChessNotationFluencyCore.framework"
test -d "$RELEASE_MAC_APP/Contents/Frameworks/ChessNotationFluencyCore.framework"
test -f "$RELEASE_IOS_APP/Frameworks/ChessNotationFluencyCore.framework/catalog.json"
test -f "$RELEASE_IOS_APP/Frameworks/ChessNotationFluencyCore.framework/games.pgnpack"
test -f "$RELEASE_MAC_APP/Contents/Frameworks/ChessNotationFluencyCore.framework/Resources/catalog.json"
test -f "$RELEASE_MAC_APP/Contents/Frameworks/ChessNotationFluencyCore.framework/Resources/games.pgnpack"
verify_no_storekit_in_release "$RELEASE_IOS_APP" "$RELEASE_IOS_APP/ChessNotationFluency"
verify_no_storekit_in_release "$RELEASE_MAC_APP" "$RELEASE_MAC_APP/Contents/MacOS/ChessNotationFluency"
otool -l "$RELEASE_MAC_APP/Contents/MacOS/ChessNotationFluency" \
    | grep -Fq "path @executable_path/../Frameworks"
if strings "$RELEASE_IOS_APP/ChessNotationFluency" \
    | grep -E "Design fixture using sample data|paintbrush.pointed" >/dev/null; then
    echo "Debug-only design fixture content leaked into the iOS Release executable" >&2
    exit 1
fi
if strings "$RELEASE_MAC_APP/Contents/MacOS/ChessNotationFluency" \
    | grep -E "Design fixture using sample data|paintbrush.pointed" >/dev/null; then
    echo "Debug-only design fixture content leaked into the Mac Release executable" >&2
    exit 1
fi

echo "ChessNotationFluency validation passed."
