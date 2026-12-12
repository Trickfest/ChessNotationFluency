#!/bin/bash
# Local rehearsal, never a release or an assertion of complete source.
set -euo pipefail
umask 077
export LC_ALL=C GIT_NO_LAZY_FETCH=1 GIT_ALLOW_PROTOCOL=''
cd "$(dirname "$0")/.."
mkdir -p .build
stage="$(mktemp -d .build/cnf-source-inputs.XXXXXX)"
echo "Private staging directory: $stage"

note() { printf '%s\n' "$*" | tee -a "$stage/INVENTORY.txt"; }
fail() { echo "Incomplete staging: $*" >&2; exit 1; }

# Only the selected Git trees are exported, never the working directories.
archive() {
    local repo="$1" name="$2" rev="$3"
    shift 3
    git -C "$repo" archive --format=tar --prefix="$name/" "$rev" -- "$@" | tar -xf - -C "$stage"
    note "$name $rev"
}

sibling() {
    local name="$1" rev="$2"
    [[ "$(git -C "../$name" rev-parse HEAD)" == "$rev" ]] || fail "Unexpected $name revision."
    [[ -z "$(git --no-optional-locks -C "../$name" status --porcelain)" ]] || fail "Dirty $name checkout."
    archive "../$name" "$name" "$rev"
}

verify() {
    local actual
    actual="$(shasum -a 256 "$1" | awk '{print $1}')"
    [[ "$actual" == "$2" ]] || fail "Unexpected SHA-256: $1"
}

note "PRIVATE REHEARSAL ONLY. Incomplete. Do not distribute."
if [[ -n "$(git --no-optional-locks status --porcelain)" ]]; then
    note "WARNING: CNF has uncommitted changes. This inventory excludes them."
fi
archive . ChessNotationFluency "$(git rev-parse HEAD)"
cnf="$stage/ChessNotationFluency"
maia=631b167d5a2d18922346ca2b468ed6f3b41b62a4
for workspace in ChessNotationFluency.xcworkspace \
                 ChessNotationFluency.xcodeproj/project.xcworkspace \
                 PlayAndRecord.xcodeproj/project.xcworkspace; do
    pin="$cnf/$workspace/xcshareddata/swiftpm/Package.resolved"
    [[ "$(plutil -extract pins.0.identity raw "$pin")" == maiaembedded &&
       "$(plutil -extract pins.0.state.version raw "$pin")" == 2.2.0 &&
       "$(plutil -extract pins.0.state.revision raw "$pin")" == "$maia" ]] || fail "Check $workspace Maia pin."
done
sibling SwiftChessTools 782a52d28e833cfb3471352cafc5c9d3841fd6ec
sibling StockfishEmbedded 0b47e66e87a01565501f0ec1f8d4dcd36b3d3ff6
sibling MaiaEmbedded "$maia"

notices="$cnf/ChessNotationFluencyApp/Notices"
cmp "$notices/CNF-AGPL-3.0.txt" "$cnf/LICENSE"
cmp "$notices/CNF-AGPL-3.0.txt" "$stage/MaiaEmbedded/LICENSE"
cmp "$notices/CNF-MIT.txt" "$stage/SwiftChessTools/LICENSE"
cmp "$notices/CNF-SwiftChessTools.txt" "$stage/SwiftChessTools/NOTICE.md"
cmp "$notices/CNF-GPL-3.0.txt" "$stage/StockfishEmbedded/ThirdParty/Stockfish/Copying.txt"
cmp "$notices/CNF-Stockfish-Authors.txt" "$stage/StockfishEmbedded/ThirdParty/Stockfish/AUTHORS"
cmp "$notices/CNF-ONNXBindings-MIT.txt" "$stage/MaiaEmbedded/ThirdParty/ONNXRuntime/LICENSE"

manifest="$stage/MaiaEmbedded/Resources/Models/maia3-79m.json"
for model in MaiaEmbedded/Resources/Models/maia3-79m.onnx StockfishEmbedded/Resources/NNUE/nn-6abd563d6cfa.nnue; do
    cp -X "../$model" "$stage/$model"
done
verify "$stage/MaiaEmbedded/Resources/Models/maia3-79m.onnx" "$(plutil -extract onnxSHA256 raw "$manifest")"
verify "$stage/StockfishEmbedded/Resources/NNUE/nn-6abd563d6cfa.nnue" 6abd563d6cfaffd0d648c21bfd0417a90984907ea824c45cf21da6d211a708df

# Optional, previously provisioned local inputs only. Never fetch here.
cache=../MaiaEmbedded/.build
if [[ -d "$cache/upstream/maia3/.git" ]]; then
    archive "$cache/upstream/maia3" maia3 "$(plutil -extract upstreamRevision raw "$manifest")"
else
    note "Missing: CSSLab Maia-3 source."
fi
if [[ -d "$cache/upstream/mobile-maia/.git" ]]; then
    archive "$cache/upstream/mobile-maia" mobile-maia "$(plutil -extract conversionRevision raw "$manifest")" \
        LICENSE THIRD_PARTY_NOTICES.md MODEL_PROVENANCE.md assets/openings/LICHESS_OPENINGS_CC0.txt \
        tool/export_maia3_onnx.py tool/requirements-maia3-onnx.txt
    cmp "$notices/CNF-CC0.txt" "$stage/mobile-maia/assets/openings/LICHESS_OPENINGS_CC0.txt"
else
    note "Missing: Mobile Maia converter, provenance and CC0 comparison."
fi
if [[ -f "$cache/checkpoints/maia3-79m.pt" ]]; then
    cp -X "$cache/checkpoints/maia3-79m.pt" "$stage/maia3-79m.pt"
    verify "$stage/maia3-79m.pt" "$(plutil -extract checkpointSHA256 raw "$manifest")"
    note "Verified editable Maia-3 checkpoint."
else
    note "Missing: editable Maia-3 checkpoint."
fi
nuget="$cache/onnx-runtime/downloads/microsoft.ml.onnxruntime.1.24.2.nupkg"
if [[ -f "$nuget" ]]; then
    verify "$nuget" 782564d3d68e87269ea1812cc94710ad06fe014faf093f01a6f89d0bd58719d3
    unzip -p "$nuget" LICENSE | tr -d '\r' | cmp - "$notices/CNF-ONNXRuntime-MIT.txt"
    unzip -p "$nuget" ThirdPartyNotices.txt | tr -d '\r' | cmp - "$notices/CNF-ONNXRuntime-Notices.txt"
    note "Verified ONNX Runtime NuGet 1.24.2 and notices; prebuilt package not copied."
else
    note "Missing: ONNX Runtime NuGet input for notice comparison."
fi

note "Still required: checkpoint model card and grants, native ONNX Runtime source and build inputs,"
note "offline dependencies, build/install instructions, clean rebuild and channel review."
note "See ChessNotationFluency/Docs/EngineLicensing.md for the full checklist."
cd "$stage"
find . -type f ! -path './SHA256SUMS' -print0 | sort -z | xargs -0 shasum -a 256 > SHA256SUMS
echo "Generated SHA256SUMS for the private inventory."
