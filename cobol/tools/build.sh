#!/usr/bin/env bash
# Build a COBOL program of cobol/ against the C library in target/release.
# Usage: cobol/tools/build.sh <source.cob> <output>   (run from the repository root)
set -euo pipefail
lib="$PWD/target/release"
cobc -x -Wall -Werror -fstatic-call -I cobol/copy "$1" -o "$2" \
  -L "$lib" -lricemath_combinatorics_capi -Wl,-rpath,"$lib"
