#!/bin/bash
# Inspect the actual built product. The source checkout alone doesn't prove
# the offline networks and notices made it into every application bundle.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
app="${1:?usage: bash Scripts/verify-play-bundle.sh path/to/ChessNotationFluency.app}"
if [[ -d "$app/Contents/MacOS" ]]; then
    resources="$app/Contents/Resources"
    frameworks="$app/Contents/Frameworks"
    binary="$app/Contents/MacOS/ChessNotationFluency"
else
    resources="$app"
    frameworks="$app/Frameworks"
    binary="$app/ChessNotationFluency"
fi
if [[ -f "$binary.debug.dylib" ]]; then
    binary="$binary.debug.dylib"
fi

verify_model() {
    local file="$resources/$1" digest
    digest="$(shasum -a 256 "$file" | awk '{print $1}')"
    if [[ "$digest" != "$2" ]]; then
        echo "Missing or unexpected offline model: $file" >&2
        exit 1
    fi
}

# An incremental build must not silently retain an older network as well.
if [[ "$(find "$resources" -type f \( -iname '*.onnx' -o -iname '*.nnue' \) | wc -l)" -ne 2 ]]; then
    echo "Expected only the Otter and Arasan networks in $app" >&2
    exit 1
fi
otter=OtterEmbedded_OtterEmbedded.bundle
if [[ -d "$resources/$otter/Contents/Resources" ]]; then
    otter="$otter/Contents/Resources"
fi
verify_model "$otter/model_fp16.onnx" d9067fafb23f13f12eb92683ca412eda6e6b8ea3b09f3fb9b504404871014536
test -s "$resources/$otter/Otter-LICENSE.txt"
test -s "$resources/$otter/Policy.txt"
arasan=ArasanEmbedded_ArasanEmbedded.bundle
if [[ -d "$resources/$arasan/Contents/Resources" ]]; then
    arasan="$arasan/Contents/Resources"
fi
verify_model "$arasan/arasanv11-20261205.nnue" 8c0299586f84a3366cbc7e1dd302fcc4faa9f3b238cee3aa5651f6e25400c635
cmp "$root/BundledContent/Openings.tsv" "$resources/Openings.tsv"
cmp "$root/BundledContent/Syzygy-v1.tsv" "$resources/Syzygy-v1.tsv"
bash "$root/Scripts/prepare-syzygy.sh" --verify "$resources/Syzygy"
for name in AGPL-3.0 GPL-3.0 MIT CC0 ONNXBindings-MIT ONNXRuntime-MIT ONNXRuntime-Notices Arasan Fathom SwiftChessTools; do
    cmp "$root/ChessNotationFluencyApp/Notices/CNF-$name.txt" "$resources/CNF-$name.txt"
done
plutil -lint "$resources/PrivacyInfo.xcprivacy"
plutil -convert json -o - "$resources/PrivacyInfo.xcprivacy" | /usr/bin/jq -e '
    def declares($type; $reason):
        any(.NSPrivacyAccessedAPITypes[];
            .NSPrivacyAccessedAPIType == $type and
            (.NSPrivacyAccessedAPITypeReasons | index($reason) != null));
    .NSPrivacyTracking == false and .NSPrivacyCollectedDataTypes == [] and
    declares("NSPrivacyAccessedAPICategoryUserDefaults"; "CA92.1") and
    declares("NSPrivacyAccessedAPICategoryFileTimestamp"; "C617.1")
' >/dev/null
test -f "$frameworks/onnxruntime.framework/onnxruntime"

# The rules module must have one type identity in both the app and core.
chess_core() {
    otool -L "$1" | awk '$1 ~ /^@rpath\/ChessCore.*\.framework\// { print $1 }'
}
core="$(chess_core "$binary")"
if [[ -z "$core" || "$core" == *$'\n'* || "$core" != "$(chess_core "$frameworks/ChessNotationFluencyCore.framework/ChessNotationFluencyCore")" ]]; then
    echo "App and training framework must share one ChessCore dependency: $app" >&2
    exit 1
fi
test -f "$frameworks/${core#@rpath/}"
echo "Verified Play & Record resources and shared frameworks: $app"
