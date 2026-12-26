# ricemath-combinatorics for R

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

## What it does

This library numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. It uses exact whole numbers.

## Install

You need R, a C compiler and Rust with Cargo. Use the full source folder. Build the C library first, then install the package from `r/`:

```sh
cargo build --release -p ricemath-combinatorics-capi
R CMD INSTALL r
```

## Example

```r
library(ricemathcombinatorics)
permutation_rank(c(2, 0, 3, 1))
#> [1] "13"
permutation_unrank("13", 4)
#> [1] 2 0 3 1
next_permutation(c(0, 1, 2))
#> [1] 0 2 1
necklace_count(4, 2)
#> [1] "6"
```

Items count from 0. A result that can be larger than 2^53 is a string of digits, so it stays exact. A `next_` function gives `NULL` after the last object.

## How to read an error

A bad input stops the call with an error. The error has the class `combinatorics_error` and one more class: `combinatorics_invalid_input`, `combinatorics_length` or `combinatorics_overflow`. The message names the input and the reason. R goes on after the error.

```r
tryCatch(permutation_rank(c(0, 0, 1)), error = function(e) conditionMessage(e))
#> [1] "permutation: must hold each of 0..n one time, with n at most 34"
```

## Functions

### `permutation_rank(p)`

Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.

- **Inputs:** `p`, a vector of whole numbers that holds each of 0 to n-1 once. n is at most 34. All numbers are dimensionless counts or positions.
- **Result:** A string of digits, counted from 0.

### `permutation_unrank(rank, n)`

Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.

- **Inputs:** `rank`, a whole number or string of digits below n!. `n`, the length, at most 34. All numbers are dimensionless counts or positions.
- **Result:** A vector with the permutation.

### `next_permutation(items)`

Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.

- **Inputs:** `items`, a vector of whole numbers. All numbers are dimensionless counts or positions.
- **Result:** The next vector in dictionary order, or `NULL` after the last one.

### `inverse(p)`

Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.

- **Inputs:** `p`, a permutation of 0 to n-1. All numbers are dimensionless counts or positions.
- **Result:** A vector with the inverse.

### `compose(p, q)`

Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.

- **Inputs:** `p` and `q`, permutations of the same length. All numbers are dimensionless counts or positions.
- **Result:** A vector `r` with `r[i] = p[q[i]]` (items count from 0).

### `inversions(p)`

Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

- **Inputs:** `p`, a permutation. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `is_even(p)`

Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

- **Inputs:** `p`, a permutation. All numbers are dimensionless counts or positions.
- **Result:** `TRUE` or `FALSE`.

### `cycle_type(p)`

Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

- **Inputs:** `p`, a permutation. All numbers are dimensionless counts or positions.
- **Result:** A vector of cycle lengths, largest first.

### `permutation_order(p)`

Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

- **Inputs:** `p`, a permutation. All numbers are dimensionless counts or positions.
- **Result:** A string of digits. (The R name is `permutation_order`, so it does not hide `order` of base R.)

### `combination_rank(n, items)`

Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.

- **Inputs:** `n`, the size of the set. `items`, a rising vector of numbers below `n`. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `combination_unrank(n, rank, k)`

Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.

- **Inputs:** `n`, the size of the set. `rank`, a whole number or string of digits. `k`, the size of the subset. All numbers are dimensionless counts or positions.
- **Result:** A rising vector of `k` numbers below `n`.

### `next_combination(n, items)`

Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.

- **Inputs:** `n`, the size of the set. `items`, a rising vector. All numbers are dimensionless counts or positions.
- **Result:** The next subset, or `NULL` after the last one.

### `gray_encode(value)`

Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

- **Inputs:** `value`, a whole number or string of digits below 2^64. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `gray_decode(code)`

Turns a Gray code back into the number it stands for.

- **Inputs:** `code`, a whole number or string of digits below 2^64. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `set_partition_rank(growth)`

Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.

- **Inputs:** `growth`, a growth string of at most 25 numbers. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `set_partition_unrank(rank, n)`

Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

- **Inputs:** `rank`, a whole number or string of digits. `n`, the number of items. All numbers are dimensionless counts or positions.
- **Result:** A growth string, a vector of `n` numbers.

### `next_set_partition(growth)`

Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

- **Inputs:** `growth`, a growth string. All numbers are dimensionless counts or positions.
- **Result:** The next growth string, or `NULL` after the last one.

### `next_integer_partition(parts)`

Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

- **Inputs:** `parts`, the parts of a partition, largest first. All numbers are dimensionless counts or positions.
- **Result:** The next partition, or `NULL` after the last one (all ones).

### `least_rotation(items)`

Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

- **Inputs:** `items`, a vector of whole numbers. All numbers are dimensionless counts or positions.
- **Result:** The start of the least rotation, counted from 0.

### `next_necklace(k, items)`

Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

- **Inputs:** `k`, the number of symbols. `items`, a necklace with symbols below `k`. All numbers are dimensionless counts or positions.
- **Result:** The next necklace, or `NULL` after the last one.

### `necklace_count(n, k)`

Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

- **Inputs:** `n`, the length. `k`, the number of symbols. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `bracelet_count(n, k)`

Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

- **Inputs:** `n`, the length. `k`, the number of symbols. All numbers are dimensionless counts or positions.
- **Result:** A string of digits.

### `prufer_encode(n, edges)`

Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

- **Inputs:** `n`, the number of vertices. `edges`, a vector of 2(n-1) vertex numbers, two for each edge. All numbers are dimensionless counts or positions.
- **Result:** A vector of n-2 numbers, the Pruefer code.

### `prufer_decode(code)`

Turns a Pruefer code back into the edges of the labelled tree that it describes.

- **Inputs:** `code`, a vector of m numbers below m+2. All numbers are dimensionless counts or positions.
- **Result:** A vector of 2(m+1) numbers, two for each edge of the tree with m+2 vertices.

## Release notes

- 0.1.0: first version. All 24 functions.

## Source

[Source folder](https://github.com/ricemath/ricemath-combinatorics/tree/main/r)

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
