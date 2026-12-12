#!/bin/bash
# Build the app from the staged sources, not the current project or SourcePackages.
set -euo pipefail
umask 077
export LC_ALL=C GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=''
root="$(cd "$(dirname "$0")/.." && pwd -P)"
stage="$(cd "${1:?usage: bash Scripts/rehearse-local-build.sh STAGE [ONNX_ZIP]}" && pwd -P)"
runtime="${2:-$HOME/Library/Caches/org.swift.swiftpm/artifacts/https___github_com_Trickfest_ONNXRuntimeAppleArtifacts_releases_download_v1_24_2_onnxruntime_1_24_2_nuget_apple_zip}"
digest=99d4d32b79e4c951a45e322e3c4c5eb08171d9b0199b68dd5c0d4c11a9e32c1d
fail() { echo "$*" >&2; exit 1; }

[[ "${stage%/*}" == "$root/.build" && "${stage##*/}" == cnf-source-inputs.* ]] || fail "Expected a private staging directory under .build."
[[ -f "$runtime" ]] || fail "Supply a local copy of the pinned ONNX Runtime release ZIP."
work="$(mktemp -d "$root/.build/cnf-local-build.XXXXXX")"
echo "Private build rehearsal: $work"
cp -X "$runtime" "$work/runtime.zip"
[[ "$(shasum -a 256 "$work/runtime.zip" | awk '{print $1}')" == "$digest" ]] || fail "ONNX Runtime ZIP checksum mismatch."

cp -RX "$stage" "$work/input"
cd "$work/input"
[[ -z "$(find . ! -type f ! -type d -print)" ]] || fail "Unexpected link or special file in inventory."
find . -type f ! -path './SHA256SUMS' -print0 | sort -z | xargs -0 shasum -a 256 | cmp - SHA256SUMS
patch -f -p1 < "$root/Scripts/local-build.patch"
unzip -q "$work/runtime.zip" -d MaiaEmbedded
workspace=ChessNotationFluency/ChessNotationFluency.xcworkspace
if grep -E 'XCRemoteSwiftPackageReference|url:' ChessNotationFluency/*.xcodeproj/project.pbxproj */Package.swift; then
    fail "Unexpected package URL in staged build inputs."
fi

build_app() {
    local platform="$1" destination="$2" configuration="$3"
    local derived="$work/$platform"
    xcodebuild -workspace "$workspace" -scheme ChessNotationFluency -configuration Release \
        -destination "$destination" -derivedDataPath "$derived" \
        -clonedSourcePackagesDirPath "$derived/SourcePackages" \
        -skipPackageUpdates -disablePackageRepositoryCache -quiet CODE_SIGNING_ALLOWED=NO build
    bash "$root/Scripts/verify-play-bundle.sh" \
        "$derived/Build/Products/$configuration/ChessNotationFluency.app"
}

build_app macOS 'platform=macOS,arch=arm64' Release
build_app iOS 'generic/platform=iOS' Release-iphoneos
echo "Unsigned app builds verified with a prebuilt ONNX Runtime; not a runtime source rebuild."
