#!/usr/bin/env bash
# Builds wasm/js/combinatorics.wasm from the Rust crate for the npm package.
# Run from anywhere: bash wasm/build-npm.sh
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --locked --release --target wasm32-unknown-unknown -p ricemath-combinatorics-wasm
cp target/wasm32-unknown-unknown/release/ricemath_combinatorics_wasm.wasm wasm/js/combinatorics.wasm
test -s wasm/js/combinatorics.wasm
cp NOTICE wasm/js/NOTICE
echo "built wasm/js/combinatorics.wasm"
