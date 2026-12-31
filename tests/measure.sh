#!/usr/bin/env bash
# Measure only already-built paths. Never publish or import an export.
set -euo pipefail
export LC_ALL=C

finit=$(jq -er '.finit' <<< "$1")
plugin=$(jq -er '.plugin' <<< "$1")
compiler=$(jq -er '.compiler' <<< "$1")
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cache="file://$work/cache?compression=zstd"

# Compare the full set of paths, their NAR hashes and references. A package
# shared by the compiler and startup programs occupies space only once.
describe() {
    nix path-info --offline --recursive --json --json-format 1 "$@" |
        jq -eS 'with_entries(.value |= {narHash, narSize, references: (.references | sort)})'
}

cache_bytes() {
    find "$work/cache" -type f -printf '%s\n' | awk '{n += $1} END {printf "%.0f\n", n}'
}

echo '## Temporary export measurements'
start=$SECONDS
describe "$finit" "$plugin" > "$work/startup.json"
jq -er 'keys[] | ltrimstr("/")' "$work/startup.json" > "$work/paths"
tar -C / -cf - --files-from="$work/paths" | zstd -q -T2 -3 -o "$work/startup.tar.zst"
zstd -qt "$work/startup.tar.zst"
printf -- '- Startup archive, %s paths, %s compressed bytes, %s seconds\n' \
    "$(jq length "$work/startup.json")" "$(stat -c %s "$work/startup.tar.zst")" "$((SECONDS-start))"

start=$SECONDS
nix copy --offline --quiet --to "$cache" "$finit" "$plugin"
startup_bytes=$(cache_bytes)
printf -- '- Startup packages, %s cache bytes, %s seconds\n' "$startup_bytes" "$((SECONDS-start))"

start=$SECONDS
nix copy --offline --quiet --to "$cache" "$compiler"
total_bytes=$(cache_bytes)
describe "$finit" "$plugin" "$compiler" > "$work/expected.json"
describe --store "$cache" "$finit" "$plugin" "$compiler" > "$work/exported.json"
cmp "$work/expected.json" "$work/exported.json"
printf -- '- Adding compiler and verifying metadata, %s extra cache bytes, %s seconds\n' \
    "$((total_bytes-startup_bytes))" "$((SECONDS-start))"
printf -- '- Combined package export, %s paths, %s NAR bytes, %s cache bytes\n' \
    "$(jq length "$work/exported.json")" "$(jq '[.[].narSize] | add' "$work/exported.json")" "$total_bytes"
printf -- '- Temporary disk usage with both formats, %s allocated bytes\n' "$(du -sB1 "$work" | cut -f1)"
