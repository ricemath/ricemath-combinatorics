# ricemath-combinatorics

Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. no_std, no allocation, exact integers.

## Status

Started. Nothing is published. `PLAN.md` lists the functions that follow.

## Example

```rust
use ricemath_combinatorics::permutation::{next_permutation, rank};
assert_eq!(rank(&[2, 0, 1]), Ok(4));
let mut items = [1, 1, 2];
assert!(next_permutation(&mut items));
assert_eq!(items, [1, 2, 1]);
```

## Functions

- `permutation::{rank, unrank, next_permutation}`
- `arithmetic::{inverse, compose, inversions, is_even, cycle_type, order}`
- `combination::{combination_rank, combination_unrank, next_combination}`
- `gray::{gray_encode, gray_decode}`
- `partition::{set_partition_rank, set_partition_unrank, next_set_partition, next_integer_partition}`

- `necklace::{least_rotation, next_necklace, necklace_count, bracelet_count}`
- `tree::{prufer_encode, prufer_decode}`

## C library

`capi/` exports all 24 functions with caller-owned buffers and status codes.
See [the C API guide](docs/c-api.md) for types, build steps and an example.

## JavaScript and TypeScript

`wasm/` builds all 24 functions to WebAssembly, without `wasm-bindgen`. The package `@ricemath/combinatorics`
in `wasm/js/` has an ES module and types. See [its guide](wasm/js/README.md). It is not published.

## Python

`python/` holds `pyrmathcombinatorics` for Python 3.10 or later. It wraps all 24 functions
with `ctypes`, types, structured errors and iterators. Each wheel includes the C library.
See [the Python guide](python/README.md). It is not published.

## Limits

Counting numbers (Bell, Stirling, Catalan, binomial tables) are in `ricemath-sequences`. Permutation groups, Young tableaux and random objects are out.

## Licence

MIT OR Apache-2.0. See `PROVENANCE.md` for the sources.
