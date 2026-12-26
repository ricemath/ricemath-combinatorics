# ricemath-combinatorics

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

This library numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. It uses exact whole numbers and never allocates memory, so it also runs in tiny programs (`no_std`).

**What you can do with it:**

- Turn an ordering of `0..n` into one number, and back: `rank` and `unrank`.
- Visit every ordering, one after the other: `next_permutation`.
- Combine, undo and describe orderings: `compose`, `inverse`, `cycle_type`, `order`.
- Count how far an ordering is from sorted, or tell if it is even or odd: `inversions`, `is_even`.
- Number and list the subsets of a given size: `combination_rank`, `combination_unrank`, `next_combination`.
- Count and list the ways to split a set into groups, or to write a number as a sum: `set_partition_rank`, `next_set_partition`, `next_integer_partition`.
- Count and list rings of coloured beads: `necklace_count`, `bracelet_count`, `next_necklace`.
- Convert between numbers and Gray codes, or between trees and short codes: `gray_encode`, `gray_decode`, `prufer_encode`, `prufer_decode`.

See [the function guide](docs/pages/functions.md) for each function, with plain words, inputs, results, errors and drawings.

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

## Specs and validation report

Each public function has a spec in `spec/`; `python3 -I tools/check_specs.py` checks them. `cargo run --example validation_report -- <path>` replays the fixtures and writes the report; the gate compares it with `docs/validation-report.json`.

## C library

`capi/` exports all 24 functions with caller-owned buffers and status codes.
See [the C API guide](docs/c-api.md) for types, build steps and an example.

A pure Go port of every function is in `go/` (package `combinatorics`, standard library only); see [docs/go.md](docs/go.md).

A native Ada 2022 port of every function is in `ada/` (crate `ricemath_combinatorics`, for Alire); see [docs/ada.md](docs/ada.md).

The Perl binding `perl/` (`Math::RiceMath::Combinatorics`) wraps the C library with FFI::Platypus; see [docs/perl.md](docs/perl.md).

- [Excel XLL](docs/excel-xll.md)

## JavaScript and TypeScript

`wasm/` builds all 24 functions to WebAssembly, without `wasm-bindgen`. The package `@ricemath/combinatorics`
in `wasm/js/` has an ES module and types. See [its guide](wasm/js/README.md). It is not published.

- [Excel add-in](docs/excel.md)
- MATLAB and Octave functions: see [docs/matlab.md](docs/matlab.md).

## Python

`python/` holds `pyrmathcombinatorics` for Python 3.10 or later. It wraps all 24 functions
with `ctypes`, types, structured errors and iterators. Each wheel includes the C library.
See [the Python guide](python/README.md).

## Java

`java/` calls all 24 C functions with the Java 22 Foreign Function and Memory API.
See [the Java guide](java/README.md) for build steps, errors and examples.
The gate needs a JDK with `javac`, `java` and `javadoc`.

<!-- bibliography:start -->
Sources: 7 of 24 public functions have a complete source and method; 17 are in the gap list. See [the bibliography](docs/pages/bibliography.md).
<!-- bibliography:end -->

## Limits

Counting numbers (Bell, Stirling, Catalan, binomial tables) are in `ricemath-sequences`. Permutation groups, Young tableaux and random objects are out.

## Licence

## Release notes

This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
