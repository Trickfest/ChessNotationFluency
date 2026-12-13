#!/bin/bash
# Run once before building. In verification mode never write or use the network.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
manifest="$root/BundledContent/Syzygy-v1.tsv"
base="https://tablebase.lichess.ovh/tables/standard"
destination="$root/BundledContent/Syzygy"
download=false
case "$#" in
    0) download=true ;;
    1|2)
        if [[ "$1" != --verify ]]; then
            echo "Usage: bash Scripts/prepare-syzygy.sh [--verify [directory]]" >&2
            exit 2
        fi
        destination="${2:-$destination}"
        ;;
    *) exit 2 ;;
esac

matches() {
    [[ -f "$1" && ! -L "$1" && "$(stat -f %z "$1")" == "$bytes" ]] &&
        [[ "$(shasum -a 256 "$1" | awk '{print $1}')" == "$digest" ]]
}

if [[ -L "$destination" ]]; then
    echo "Expected a real directory at $destination" >&2
    exit 1
fi
if $download; then
    mkdir -p "$destination"
fi
if [[ ! -d "$destination" ]]; then
    echo "Missing tablebases. Run bash Scripts/prepare-syzygy.sh before building." >&2
    exit 1
fi

total=0
count=0
while IFS=$'\t' read -r name bytes digest; do
    if [[ "$name" == filename ]]; then continue; fi
    if [[ ! "$name" =~ ^K[QRBNP]{1,2}vK[QRBNP]?\.rtb[wz]$ ||
          ! "$bytes" =~ ^[0-9]+$ || ! "$digest" =~ ^[0-9a-f]{64}$ ]]; then
        echo "Invalid tablebase manifest entry: $name" >&2
        exit 1
    fi
    file="$destination/$name"
    if ! matches "$file"; then
        if ! $download; then
            echo "Missing or damaged tablebase: $file" >&2
            exit 1
        fi
        kind=wdl
        if [[ "$name" == *.rtbz ]]; then kind=dtz; fi
        echo "Fetching $name"
        temp="$(mktemp "$destination/.incoming.XXXXXXXX")"
        trap 'rm -f "$temp"' EXIT
        curl -q --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 120 \
            "$base/3-4-5-$kind/$name" -o "$temp"
        if ! matches "$temp"; then
            echo "Checksum or size mismatch: $name" >&2
            exit 1
        fi
        chmod 644 "$temp"
        mv -f "$temp" "$file"
        trap - EXIT
    fi
    total=$((total + bytes))
    count=$((count + 1))
done < "$manifest"

# A folder reference copies everything. Reject stray files and duplicate entries.
test "$count" = 80
test "$total" = 50577152
diff -u <(tail -n +2 "$manifest" | cut -f1 | LC_ALL=C sort) <(ls -1A "$destination" | LC_ALL=C sort)
echo "Verified $count Syzygy files ($total bytes)."
