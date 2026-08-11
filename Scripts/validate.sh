#!/bin/bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$REPO_ROOT/ChessNotationFluency.xcodeproj"
SCHEME="ChessNotationFluency"
IPHONE_NAME="${IOS_SIMULATOR_NAME:-iPhone 17 Pro}"
IPAD_NAME="${IPADOS_SIMULATOR_NAME:-iPad Pro 13-inch (M5)}"
VALIDATION_ROOT="$REPO_ROOT/.build/xcode-validation"

run_xcodebuild() {
    xcodebuild \
        -project "$PROJECT" \
        -scheme "$SCHEME" \
        -configuration Debug \
        "$@"
}

echo "Running iPhone unit and UI tests on $IPHONE_NAME"
run_xcodebuild \
    -destination "platform=iOS Simulator,name=$IPHONE_NAME,OS=latest" \
    -derivedDataPath "$VALIDATION_ROOT/iphone" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/iphone/SourcePackages" \
    test

echo "Building the iPad application on $IPAD_NAME"
run_xcodebuild \
    -destination "platform=iOS Simulator,name=$IPAD_NAME,OS=latest" \
    -derivedDataPath "$VALIDATION_ROOT/ipad" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/ipad/SourcePackages" \
    build

echo "Running macOS unit tests"
run_xcodebuild \
    -destination "platform=macOS,arch=arm64" \
    -derivedDataPath "$VALIDATION_ROOT/macos" \
    -clonedSourcePackagesDirPath "$VALIDATION_ROOT/macos/SourcePackages" \
    -only-testing:ChessNotationFluencyTests \
    test

IPHONE_APP="$VALIDATION_ROOT/iphone/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app"
IPAD_APP="$VALIDATION_ROOT/ipad/Build/Products/Debug-iphonesimulator/ChessNotationFluency.app"
MAC_APP="$VALIDATION_ROOT/macos/Build/Products/Debug/ChessNotationFluency.app"

echo "Verifying embedded app-owned frameworks"
test -d "$IPHONE_APP/Frameworks/ChessNotationFluencyCore.framework"
test -d "$IPAD_APP/Frameworks/ChessNotationFluencyCore.framework"
test -d "$MAC_APP/Contents/Frameworks/ChessNotationFluencyCore.framework"

echo "Verifying the Mac embedded-framework runpath"
otool -l "$MAC_APP/Contents/MacOS/ChessNotationFluency.debug.dylib" \
    | grep -Fq "path @executable_path/../Frameworks"

echo "ChessNotationFluency validation passed."
