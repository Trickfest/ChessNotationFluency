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

verify_hash() {
    local file="$resources/$1" digest
    digest="$(shasum -a 256 "$file" | awk '{print $1}')"
    if [[ "$digest" != "$2" ]]; then
        echo "Missing or unexpected resource: $file" >&2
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
verify_hash "$otter/model_fp16.onnx" d9067fafb23f13f12eb92683ca412eda6e6b8ea3b09f3fb9b504404871014536
verify_hash "$otter/Otter-LICENSE.txt" 0fac9cb5c999e2d8e1e6d0deb5c19c05ec541ce05823c745a6380c9f2098fa52
verify_hash "$otter/Policy.txt" 626c9838e5ebd41bbc84d4b7d54a37c5dcc6a0da921d144e735ae27bbf5f8a90
arasan=ArasanEmbedded_ArasanEmbedded.bundle
if [[ -d "$resources/$arasan/Contents/Resources" ]]; then
    arasan="$arasan/Contents/Resources"
fi
verify_hash "$arasan/arasanv11-20261205.nnue" 8c0299586f84a3366cbc7e1dd302fcc4faa9f3b238cee3aa5651f6e25400c635
verify_hash Openings.tsv 72b89d98a7b629de56c7bef7c70fd56f1ca8e5471073e8f8d7f627928e5359f0
verify_hash Syzygy-v1.tsv 33df4aafbe54369e1ab6d0d2d0ec5c683b8014f2811c6443c7fceeeaa006ceb8
cmp "$root/BundledContent/Openings.tsv" "$resources/Openings.tsv"
cmp "$root/BundledContent/Syzygy-v1.tsv" "$resources/Syzygy-v1.tsv"
bash "$root/Scripts/prepare-syzygy.sh" --verify "$resources/Syzygy"
cmp "$root/LICENSE" "$resources/CNF-MIT.txt"
notices=(MIT CC0 ONNXRuntime-MIT ONNXRuntime-Notices Runtime-Supplement Eigen-SOURCE Arasan Fathom SwiftChessTools)
bundled=("$resources"/CNF-*.txt)
if [[ "${#notices[@]}" -ne "${#bundled[@]}" ]]; then
    echo "Missing or stale CNF notices: clean and rebuild $app" >&2
    exit 1
fi
for name in "${notices[@]}"; do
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
if [[ "${CNF_NATIVE_RUNTIME:-0}" == "1" ]]; then
    python3 -B "$root/Scripts/AppleRuntime/runtime_privacy.py" "$app"
fi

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
