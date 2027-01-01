#!/usr/bin/env bash
set -euo pipefail

binary="${1:?expected a universal executable}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

check_slice() {
    local arch="$1" sdk="$2" lib
    local -a libraries
    "$IK_TC/lipo" -thin "$arch" "$binary" -output "$work/$arch"
    "$IK_TC/nm" -m -u "$work/$arch" | awk '/external/ && !/weak/ {
        for (i = 1; i < NF; i++) if ($i == "external") print $(i+1)
    }' | sort -u > "$work/need"
    test -s "$work/need"
    libraries=("$sdk"/usr/lib/*.dylib "$sdk"/usr/lib/system/*.dylib)
    while read -r lib _; do
        [[ "$lib" == /* ]] || continue
        if [[ ! -f "$sdk$lib" ]]; then
            echo "missing $lib in $sdk" >&2
            return 1
        fi
        libraries+=("$sdk$lib")
        while read -r reexport; do
            libraries+=("$sdk$reexport")
        done < <("$IK_TC/otool" -arch "$arch" -l "$sdk$lib" | awk '/LC_REEXPORT_DYLIB/ { getline; getline; print $2 }')
    done < <("$IK_TC/otool" -L "$work/$arch" | tail -n +2)
    for lib in "${libraries[@]}"; do
        [[ -f "$lib" && ! -L "$lib" ]] || continue
        "$IK_TC/nm" -arch "$arch" -gU "$lib" 2>/dev/null | awk '$1 == "I" {print $2; next} {print $NF}' || continue
    done | sort -u > "$work/have"
    comm -23 "$work/need" "$work/have" > "$work/missing"
    if [[ -s "$work/missing" ]]; then
        echo "$arch missing imports in ${sdk##*/}" >&2
        cat "$work/missing" >&2
        return 1
    fi
    echo "$arch $(wc -l < "$work/need") strong imports in ${sdk##*/}"
}

check_slice armv7 "$IK_SDK_V5"
check_slice arm64 "$IK_SDK_V7_RUNTIME"
