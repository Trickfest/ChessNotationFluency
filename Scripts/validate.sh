#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE="${CNF_NATIVE_WORKSPACE:-$REPO_ROOT/ChessNotationFluency.xcworkspace}"
if [[ -n "${CNF_NATIVE_WORKSPACE:-}" ]]; then
    export CNF_NATIVE_RUNTIME=1
fi
PROJECT="$REPO_ROOT/ChessNotationFluency.xcodeproj"
SCHEME="ChessNotationFluency"
IPHONE_NAME="${IOS_SIMULATOR_NAME:-iPhone 18 Pro}"
COMPACT_IPHONE_NAME="${COMPACT_IOS_SIMULATOR_NAME:-iPhone 17e}"
IPAD_NAME="${IPADOS_SIMULATOR_NAME:-iPad Pro 13-inch (M5)}"
VALIDATION_ROOT="${CNF_VALIDATION_ROOT:-$REPO_ROOT/.build/xcode-validation}"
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
    test "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-write' "$MACOS_ENTITLEMENTS")" = "true"
    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-only' "$MACOS_ENTITLEMENTS" >/dev/null 2>&1

    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.app-sandbox' "$IOS_ENTITLEMENTS" >/dev/null 2>&1
    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-only' "$IOS_ENTITLEMENTS" >/dev/null 2>&1
    ! /usr/libexec/PlistBuddy -c 'Print :com.apple.security.files.user-selected.read-write' "$IOS_ENTITLEMENTS" >/dev/null 2>&1

    test "$(grep -Fc 'CODE_SIGN_ENTITLEMENTS = ChessNotationFluencyApp/ChessNotationFluency.entitlements;' "$project_file")" -eq 2
    test "$(grep -Fc '"CODE_SIGN_ENTITLEMENTS[sdk=macosx*]" = ChessNotationFluencyApp/ChessNotationFluency.macOS.entitlements;' "$project_file")" -eq 2
}

run_xcodebuild() {
    xcodebuild \
        -workspace "$WORKSPACE" \
        -scheme "$SCHEME" \
        -configuration Debug -parallel-testing-enabled NO \
        "$@"
}

run_release_xcodebuild() {
    xcodebuild \
        -workspace "$WORKSPACE" \
        -scheme "$SCHEME" \
        -configuration Release \
        "$@"
}

echo "Verifying the offline Syzygy tablebases"
bash "$SCRIPT_DIR/prepare-syzygy.sh" --verify

echo "Verifying the absence of StoreKit configuration references"
verify_storekit_configuration_removed

echo "Verifying platform-specific entitlement sources"
verify_platform_entitlement_sources

echo "Testing the shared scoresheet, storage, speech and offline engine adapters"
# Use a separate test host and one instance at a time: Arasan owns process-wide native state.
xcodebuild -workspace "$WORKSPACE" -scheme PlayAndRecord \
    -configuration Debug -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$VALIDATION_ROOT/scoresheet" -parallel-testing-enabled NO \
    -only-testing:PlayAndRecordTests CODE_SIGN_IDENTITY=- test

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
        -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveTrainingPassesSystemAccessibilityAudit \
        test

    echo "Running supporting-surface system accessibility audit in a fresh XCTest invocation"
    echo "Isolation avoids stale accessibility-auditor state after the long primary UI suite"
    run_xcodebuild \
        -destination "platform=iOS Simulator,name=$IPHONE_NAME,OS=latest" \
        -derivedDataPath "$VALIDATION_ROOT/iphone-accessibility-audit" \
        -clonedSourcePackagesDirPath "$VALIDATION_ROOT/iphone-accessibility-audit/SourcePackages" \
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
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testBundledOtterReplyReviewAndTakeBack \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testLongVariationKeepsKeypadUsableAndShowsFullNameInReview \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testFiftyMoveCorrectionAndImmediateAnnotations \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testDistantConflictOffersFixRevisitAndUndoOnLiveBoard \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testLargeTypeCorrectionAndAnnotationRemainReachable \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests/testTwentiethRowJumpAndRotationKeepLiveInput \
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

if [[ "${STOP_AFTER_COMPACT_IOS:-0}" == "1" ]]; then
    echo "Stopped at the iPhone checkpoint. Full validation has NOT passed yet."
    exit 0
fi

echo "Running representative iPad UI and layout tests on $IPAD_NAME"
run_xcodebuild \
    -destination "platform=iOS Simulator,name=$IPAD_NAME,OS=latest" \
    -derivedDataPath "$VALIDATION_ROOT/ipad" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/ipad/SourcePackages" \
    -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testDevelopmentBuildIdentityMatchesBetweenHomeAndAbout \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPrimaryTrainingPresentations \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPortraitTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testLandscapeTrainingGeometryKeepsBoardAndEssentialControlsVisible \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyLaunchTests/testPracticeConfigurationAdaptsDirectionChoicesToAvailableWidth \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLiveRecoveryControlsAdaptAcrossOrientationsAndAccessibilityText \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testInjectedPhysicalKeyboardStateTogglesKeypadWithoutMovingStageAndPreservesBuffer \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testVisibleKeypadAcceptsHardwareTypingAndRejectsUnsupportedCharacters \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testRapidHardwareEditsSurviveKeypadClearsAfterAdvancing \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testMoveStripRedactsCurrentSANAndRevealsOnlyPlayedMoves \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testTouchOnlyTypedPracticeAlwaysUsesAppKeypadWithoutSoftwareKeyboard \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testRegularLibraryOpensWithStableReadableColumns \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testLibrarySearchSurvivesNavigationAndRotation \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testFreshProfileImportsAndRetainsPGNWithoutPurchase \
    -only-testing:ChessNotationFluencyUITests/ChessNotationFluencyFunctionalUITests/testSettingsShowsIncludedGamesWithoutPurchaseControls \
    test

if [[ "${RUN_MAC_UI_TESTS:-0}" == "1" ]]; then
    echo "Running optional representative macOS fixed-stage UI test"
    run_xcodebuild \
        -destination "platform=macOS,arch=arm64" \
        -derivedDataPath "$VALIDATION_ROOT/macos-ui" \
        -only-testing:ChessNotationFluencyUITests/PlayAndRecordProductTests \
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

echo "Building the arm64 iOS Simulator Release application"
run_release_xcodebuild \
    -destination "generic/platform=iOS Simulator" \
    -derivedDataPath "$VALIDATION_ROOT/release-ios" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/release-ios/SourcePackages" \
    ARCHS=arm64 CODE_SIGNING_ALLOWED=NO \
    build

echo "Building the arm64 macOS Release application"
run_release_xcodebuild \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$VALIDATION_ROOT/release-macos" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/release-macos/SourcePackages" \
    CODE_SIGNING_ALLOWED=NO \
    build

bash "$SCRIPT_DIR/verify-products.sh"

echo "ChessNotationFluency validation passed."
