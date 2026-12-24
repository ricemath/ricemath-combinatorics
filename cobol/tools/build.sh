#!/usr/bin/env bash
# Build a COBOL program against the C library in target/release.
# Run from the repository root.
# Usage: cobol/tools/build.sh <source.cob> <output> [-j]
# The output must be in target/release. With -j the program also runs.
set -euo pipefail
run=()
if [ "${3:-}" = "-j" ]; then run=(-j); fi
cobc -x "${run[@]}" -Wall -Wno-others -Werror -fstatic-call -I cobol/copy \
  "$1" -o "$2" -L target/release -lricemath_combinatorics_capi \
  -Q '-Wl,-rpath,$ORIGIN'
