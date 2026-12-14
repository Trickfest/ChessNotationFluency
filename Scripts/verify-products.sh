#!/bin/bash
# Recheck the completed gate's products without running the tests again.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VALIDATION_ROOT="${CNF_VALIDATION_ROOT:-$SCRIPT_DIR/../.build/xcode-validation}"
if [[ -n "${CNF_NATIVE_WORKSPACE:-}" ]]; then
    export CNF_NATIVE_RUNTIME=1
fi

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
    | grep -F "path @executable_path/../Frameworks" >/dev/null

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
    | grep -F "path @executable_path/../Frameworks" >/dev/null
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

echo "Verifying 2.0 runtime, offline engine models, privacy and notices"
for product in "$IPHONE_APP" "$IPAD_APP" "$MAC_APP" "$RELEASE_IOS_APP" "$RELEASE_MAC_APP"; do
    bash "$SCRIPT_DIR/verify-play-bundle.sh" "$product"
done

if [[ -n "${CNF_NATIVE_WORKSPACE:-}" ]]; then
    verify_selection() {
        python3 -B "$SCRIPT_DIR/AppleRuntime/verify_selection.py" "$CNF_NATIVE_WORKSPACE" \
            "$VALIDATION_ROOT/$1/SourcePackages" "$VALIDATION_ROOT/$1/Build/Products/$2" "$3"
    }
    verify_selection iphone Debug-iphonesimulator iphonesimulator
    verify_selection ipad Debug-iphonesimulator iphonesimulator
    verify_selection macos Debug macosx
    verify_selection release-ios Release-iphonesimulator iphonesimulator
    verify_selection release-macos Release macosx
fi

echo "Built-product checks passed. No tests executed by this script."
