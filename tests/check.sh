#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

compiler=$1
target=$2
init=$3
plugins=$4
loader=$5
report=$6
plugin=$plugins/finix-setup.so

# Test the cross compiler's defaults without adding any CPU flags here.
machine=$("$compiler" -dumpmachine)
if [[ "$machine" != "$target" ]]; then
    echo "Expected $target, got $machine" >&2
    exit 1
fi
"$compiler" -dM -E -x c /dev/null > macros
for feature in __i586__ __pentium_mmx__ __MMX__; do
    grep -Fx "#define $feature 1" macros
done
if grep -E '^#define (__i686__|__SSE__|__SSE2__) ' macros; then
    echo 'Compiler targets features newer than a Pentium MMX' >&2
    exit 1
fi

# Inspect the target files with host tools. Never run Finit on the build host.
test -x "$init"
check_elf32() {
    local binary=$1
    echo "Checking $binary"
    readelf -h "$binary" > header
    grep -E 'Class: +ELF32$' header
    grep -E 'Machine: +Intel 80386$' header
}
check_elf32 "$init"
test -x "$loader"
readelf -lW "$init" > segments
grep -F "Requesting program interpreter: $loader]" segments
check_elf32 "$plugin"
grep -E 'Type: +DYN ' header
if ! grep -aFq -- "$plugins" "$init"; then
    echo 'Finit does not contain the configured plugin directory' >&2
    exit 1
fi

{
    echo '## Finix startup checks'
    echo "- Compiler target $machine, Pentium MMX without SSE or SSE2"
    echo "- Finit is 32-bit x86, $(stat -Lc %s "$init") bytes"
    echo "- finix-setup.so is 32-bit x86, $(stat -Lc %s "$plugin") bytes"
    echo '- Finit uses the target glibc loader and contains the matching plugin directory'
} > "$report"
