#!/bin/bash
# Maintainers only. Ordinary builds use the checked-in position index.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
revision=48a8c0e733facfdc9a3723fe882e51ec28014074
inputs="$root/.build/openings/$revision"
mkdir -p "$inputs"
for volume in a b c d e; do
    curl -q --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 60 \
        "https://raw.githubusercontent.com/lichess-org/chess-openings/$revision/$volume.tsv" \
        -o "$inputs/$volume.tsv"
done
(
    cd "$inputs"
    shasum -a 256 -c "$root/Tools/OpeningIndex/SHA256SUMS"
)
swift run --package-path "$root/Tools/OpeningIndex" -c release OpeningIndex \
    "$inputs" "$root/BundledContent/Openings.tsv"
