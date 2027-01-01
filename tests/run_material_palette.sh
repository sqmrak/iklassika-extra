#!/usr/bin/env bash
set -euo pipefail
out=$(mktemp -d "${TMPDIR:-/tmp}/ik-material-test.XXXXXX")
trap 'rm -rf "$out"' EXIT
root=third_party/material-color-utilities/cpp
"${CXX:-c++}" -std=c++17 -Ithird_party/material-color-utilities \
  tests/test_material_palette.cc "$root"/blend/blend.cc "$root"/cam/cam.cc \
  "$root"/cam/hct.cc "$root"/cam/hct_solver.cc "$root"/cam/viewing_conditions.cc \
  "$root"/contrast/contrast.cc "$root"/dislike/dislike.cc "$root"/dynamiccolor/dynamic_color.cc \
  "$root"/dynamiccolor/dynamic_scheme.cc "$root"/dynamiccolor/material_dynamic_colors.cc \
  "$root"/palettes/tones.cc "$root"/scheme/scheme_tonal_spot.cc "$root"/utils/utils.cc \
  -o "$out/test"
"$out/test"
