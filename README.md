# ricemath-combinatorics

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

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

## Install

```text
cargo add ricemath-combinatorics
```

For a system without the standard library, add this line to `Cargo.toml`:

```toml
ricemath-combinatorics = { version = "0.1.0", default-features = false }
```

The `std` feature is an empty compatibility feature; the crate always uses `no_std`.

## Quick start

```rust
use ricemath_combinatorics::permutation::{next_permutation, rank};

fn main() {
    println!("{:?}", rank(&[2, 0, 1]));
    let mut items = [1, 1, 2];
    next_permutation(&mut items);
    println!("{items:?}");
}
```

It prints:

```text
Ok(4)
[1, 2, 1]
```

## Guides

The [task guides](docs/guide/index.md) show the most common tasks with a complete example, in Rust and in Python.

## Functions

The [function guide](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/functions.md) lists each function with plain words, inputs, results, errors and drawings.

Number types: `name` takes `f64`. `name_f32` takes `f32` and rounds once. `name_u` takes measured numbers. `name_ratio` takes integers and exact ratios. A ratio result stays exact when its formula uses only whole powers and `+`, `-`, `*` or `/`, and the result fits. An integer that `f64` cannot hold, such as `9_007_199_254_740_993_i64`, is an error. For example, `4.0_f64` is an `f64`, `4.0_f32` is an `f32`, a measured value can carry `4.0` with its uncertainty, and `Fraction::from_int(4)` is exact. See `docs/number-forms.tsv` for the list.

## C library

`capi/` exports all 24 functions with caller-owned buffers and status codes.
See [the C API guide](docs/c-api.md) for types, build steps and an example.

A pure Go port of every function is in `go/` (package `combinatorics`, standard library only); see [docs/go.md](docs/go.md).

A native Ada 2022 port of every function is in `ada/` (crate `ricemath_combinatorics`, for Alire); see [docs/ada.md](docs/ada.md).

The Perl binding `perl/` (`Math::RiceMath::Combinatorics`) wraps the C library with FFI::Platypus; see [docs/perl.md](docs/perl.md).

- [Excel XLL](docs/excel-xll.md)

## JavaScript and TypeScript

`wasm/` builds all 24 functions to WebAssembly, without `wasm-bindgen`. The package `@ricemath/combinatorics`
in `wasm/js/` has an ES module and types. See [its guide](wasm/js/README.md). 

- [Excel add-in](docs/excel.md)
- MATLAB and Octave functions: see [docs/matlab.md](docs/matlab.md).

## Python

`python/` holds `pyrmathcombinatorics` for Python 3.10 or later. It wraps all 24 functions
with `ctypes`, types, structured errors and iterators. Each wheel includes the C library.
See [the Python guide](python/README.md).

## Java

`java/` calls all 24 C functions with the Java 22 Foreign Function and Memory API.
See [the Java guide](java/README.md) for build steps, errors and examples.
The [bibliography](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/bibliography.md) names the source of each function.

## Limits

Counting numbers (Bell, Stirling, Catalan, binomial tables) are in `ricemath-sequences`. Permutation groups, Young tableaux and random objects are out.

## Licence


This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

## Release notes

Version 0.1.0 has all 24 functions in Rust, with a C library and ports for Go, Python, JavaScript and TypeScript, Java, C# and .NET, COBOL, Fortran, R, Perl, Ada, MATLAB and Octave, and Excel. The [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) lists each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
