# ricemath-combinatorics for Blood

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

Blood itself is pre-alpha. It changes often and is not for production use.
This package is tested with Blood 0.0.25 only.

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. The package is written in Blood. It calls no C or Rust library.

## Install

Blood has no package registry. Add the Git source with `blood pkg add`.
Use a tag that exists or a full 40-character commit. This example pins a full
commit that contains the library:

```sh
blood pkg add https://github.com/ricemath/ricemath-combinatorics.git --rev=c5d07be283e2344f170fdec6ae5d5a62e6164b66 --path=blood/combinatorics
```

The command adds a dependency named `ricemath_combinatorics`.
See `blood pkg add --help` and `blood guide packages` for the package commands.
The [source folder](https://github.com/ricemath/ricemath-combinatorics/tree/main/blood/combinatorics)
is part of this repository. A full checkout also has the example workspace member.
With Blood 0.0.25 and Clang 16 or later installed, run the example from the checkout:

```sh
mkdir -p target/blood
(cd blood && ulimit -v 8388608 && BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 nice -n 10 blood build example.main -o ../target/blood/example)
target/blood/example
```

## Complete example

This is the complete `blood/example/main.blood`. Its package declares the
`ricemath_combinatorics` dependency and the `.Stdio` capability.

```blood
namespace example

pub fn main() needs { std.sys.Stdio } {
    let p: [u64] = [2u64, 0u64, 1u64]
    let r = ricemath_combinatorics.rank(p) catch { e => {
        std.sys.Stdio.eprintln(e.message())
        return
    } }
    std.sys.Stdio.write_out("rank = ${r.lo} (high word = ${r.hi})\n") catch { _ => {
        std.sys.Stdio.eprintln("cannot write output")
        return
    } }
    let out = Vec.filled<u64>(3u64, 0u64)
    ricemath_combinatorics.inverse(p, mut out) catch { e => {
        std.sys.Stdio.eprintln(e.message())
        return
    } }
    std.sys.Stdio.write_out("inverse = [${out[0]}, ${out[1]}, ${out[2]}]\n") catch { _ => {
        std.sys.Stdio.eprintln("cannot write output")
        return
    } }
    let _ = ricemath_combinatorics.rank([0u64, 0u64]) catch { e => {
        std.sys.Stdio.write_out("${e.message()}\n") catch { _ => {
            std.sys.Stdio.eprintln("cannot write output")
            return
        } }
        return
    } }
}
```

Output:

```text
rank = 4 (high word = 0)
inverse = [1, 2, 0]
permutation: must hold each of 0..n one time, with n at most 34
```

## Inputs and results

All inputs and results have no physical unit. Labels, lengths, positions and
ranks are dimensionless whole numbers. Positions and ranks start at zero.
Blood uses `u64` labels and slice elements. Functions take slices as `[u64]`;
`mut` lets a function change the caller's buffer. Allocate each output and work
buffer before the call. A `Vec<u64>` can supply that storage.

Ranks and counts use `Wide { hi: u64, lo: u64 }`. Its value is `hi * 2^64 + lo`.
Use `Wide { hi: 0u64, lo: value }` for a rank that fits in one word.
The maximum value is 2^128 - 1. The `next_permutation` function also accepts
ordered copyable items. `least_rotation` accepts `u64` items.
There are no floating-point functions.

## Errors

A function declared with `fails { Error }` needs `catch { e => ... }`.
`e.message()` gives the argument and the rule, as the example shows.
`Error.InvalidInput` has `name` and `reason` fields. `Error.Length` has `name`,
`expected` and `found`. `Error.Overflow` has the function name. `Error.Write`
means that the writer failed. Use a match on the error to select a recovery.
Functions that return `bool` use `false` at the end of a list.
`next_integer_partition` returns `.None` at the end and `.Some(length)` otherwise.

## Functions

The plain descriptions below come from the [function guide](../docs/pages/functions.md).
For Blood, read `usize` as `u64`, `u128` as `Wide`, and Rust slice notation as
Blood slice notation. Each signature gives the Blood inputs and result.
The functions are in the `ricemath_combinatorics` namespace.

### rank

`rank(permutation: [u64]) -> Wide fails { Error }`

Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.

**Inputs:** `permutation`, a slice of `usize`. It must hold each of `0..n` one time, with `n` at most 34.

**Result:** The rank as a `u128`, counted from 0. `rank(&[2, 0, 1])` is 4.

### unrank

`unrank(rank: Wide, mut out: [u64]) -> () fails { Error }`

Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.

**Inputs:** `rank`, a `u128` below `n!`. `out`, a slice of `usize` whose length `n` is at most 34. The function fills all of `out`.

**Result:** `out` holds the permutation. `unrank(4, &mut out)` with a length of 3 gives `[2, 0, 1]`.

### next_permutation

`next_permutation<T: std.Ord + std.Copy>(mut items: [T]) -> bool`

Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.

**Inputs:** `items`, a mutable slice of any type that has an order (`Ord`). Equal items are allowed.

**Result:** `true` and the slice holds the next arrangement. `false` and the slice is sorted, when it was the last one.

### inverse

`inverse(p: [u64], mut out: [u64]) -> () fails { Error }`

Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.

**Inputs:** `p`, a permutation of `0..p.len()` (the empty slice is valid). `out`, a mutable slice with at least `p.len()` items.

**Result:** `out[p[i]] = i`. `inverse(&[2, 0, 1], &mut out)` gives `[1, 2, 0]`. Items of `out` after `p.len()` do not change.

### compose

`compose(p: [u64], q: [u64], mut out: [u64]) -> () fails { Error }`

Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.

**Inputs:** `p` and `q`, permutations of `0..n` with the same length. `out`, a mutable slice with at least `n` items.

**Result:** `out[i] = p[q[i]]`. `compose(&[2, 0, 1], &[1, 0, 2], &mut out)` gives `[0, 2, 1]`.

### inversions

`inversions(p: [u64]) -> u64 fails { Error }`

Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** The number of pairs `i < j` with `p[i] > p[j]`, as a `u64`. `inversions(&[2, 0, 1])` is 2. The empty input has 0.

### is_even

`is_even(p: [u64]) -> bool fails { Error }`

Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** `true` when the number of inversions is even. `is_even(&[1, 0, 2])` is `false`. The empty input is even.

### cycle_type

`cycle_type(p: [u64], mut out: [u64]) -> u64 fails { Error }`

Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

**Inputs:** `p`, a permutation of `0..p.len()`. `out`, a mutable slice with at least as many items as `p` has cycles (`p.len()` is always enough).

**Result:** The number of cycles. The first that many items of `out` hold the lengths, largest first. `cycle_type(&[1, 0, 2], &mut out)` returns 2 and `out` is `[2, 1, 0]`. Fixed points have length 1.

### order

`order(p: [u64]) -> Wide fails { Error }`

Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** The least common multiple of the cycle lengths, as a `u128`. `order(&[1, 2, 0, 4, 3])` is 6. The empty input has order 1.

### combination_rank

`combination_rank(n: u64, items: [u64]) -> Wide fails { Error }`

Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.

**Inputs:** `n`, the size of the set. `items`, a slice of `usize` in strictly rising order, each below `n`. Its length is `k`.

**Result:** The rank as a `u128`, counted from 0. `combination_rank(4, &[2, 3])` is 5.

### combination_unrank

`combination_unrank(n: u64, rank: Wide, mut out: [u64]) -> () fails { Error }`

Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.

**Inputs:** `n`, the size of the set. `rank`, a `u128` below `C(n, k)`. `out`, a slice whose length `k` is at most `n`.

**Result:** `out` holds the subset in rising order. `combination_unrank(4, 5, &mut out)` with a length of 2 gives `[2, 3]`.

### next_combination

`next_combination(n: u64, mut items: [u64]) -> bool`

Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.

**Inputs:** `n`, the size of the set. `items`, a mutable slice in strictly rising order, each item below `n`.

**Result:** `true` when `items` now holds the next subset. `next_combination(4, &mut [0, 3])` gives `[1, 2]`.

### gray_encode

`gray_encode(value: u64) -> u64`

Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

**Inputs:** `value`, a `u64`. Every value is valid.

**Result:** The Gray code, a `u64`. `gray_encode(3)` is 2.

### gray_decode

`gray_decode(code: u64) -> u64`

Turns a Gray code back into the number it stands for.

**Inputs:** `code`, a `u64`. Every value is valid.

**Result:** The number whose Gray code is `code`. `gray_decode(2)` is 3. `gray_decode(gray_encode(1000))` is 1000.

### set_partition_rank

`set_partition_rank(growth: [u64]) -> Wide fails { Error }`

Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.

**Inputs:** `growth`, a slice of `usize` with at most 25 items. The first item is 0. Each later item is at most one above the largest item so far. The empty slice is valid.

**Result:** The rank as a `u128`, counted from 0. `set_partition_rank(&[0, 1, 0])` is 2.

### set_partition_unrank

`set_partition_unrank(rank: Wide, mut out: [u64]) -> () fails { Error }`

Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

**Inputs:** `rank`, a `u128`. `out`, a slice whose length `n` is at most 25. The length of `out` is the number of items. The rank must be below the number of set partitions of `n` items. An empty `out` accepts rank 0.

**Result:** `out` holds the string. `set_partition_unrank(2, &mut out)` with a length of 3 gives `[0, 1, 0]`.

### next_set_partition

`next_set_partition(mut growth: [u64]) -> bool`

Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

**Inputs:** `growth`, a mutable slice of `usize` with at most 25 items. It must be a valid restricted growth string.

**Result:** `true` when `growth` now holds the next string. `[0, 0, 1]` becomes `[0, 1, 0]`.

### next_integer_partition

`next_integer_partition(mut parts: [u64], len: u64) -> Option<u64> fails { Error }`

Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

**Inputs:** `parts`, a mutable slice of `usize`. `len`, the number of active parts. The first `len` items must be positive and not rising. Start with `[n]` in a buffer of length `n`.

**Result:** `Some(new_len)`, the new active length, or `None` when no next partition exists (all parts are 1, or `len` is 0). With `parts = [4, 0, 0, 0]` and `len = 1`, the call returns `Some(2)` and `parts` is `[3, 1, 0, 0]`.

### least_rotation

`least_rotation(items: [u64]) -> u64`

Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

**Inputs:** `items`, a slice of `u64`. The empty slice is valid.

**Result:** The smallest start of the rotation that is first in dictionary order. `least_rotation(&[1, 0, 1, 0])` is 1. The empty slice gives 0.

### next_necklace

`next_necklace(k: u64, mut items: [u64]) -> bool fails { Error }`

Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

**Inputs:** `k`, the number of symbols (positive). `items`, a mutable slice of symbols below `k` that is already its own least rotation. Start with all zeros.

**Result:** `Ok(true)` when `items` now holds the next necklace. `next_necklace(2, &mut [0, 0, 0])` gives `Ok(true)` and `[0, 0, 1]`. `Ok(false)` at the last necklace, and `items` is reset to zeros. The empty slice has one necklace and gives `Ok(false)`.

### necklace_count

`necklace_count(n: u64, k: u64) -> Wide fails { Error }`

Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

**Inputs:** `n`, the length, from 0. `k`, the number of symbols, at least 1.

**Result:** The count as a `u128`. `necklace_count(6, 2)` is 14. The empty ring (`n = 0`) counts as one.

### bracelet_count

`bracelet_count(n: u64, k: u64) -> Wide fails { Error }`

Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

**Inputs:** `n`, the length, from 0. `k`, the number of symbols, at least 1.

**Result:** The count as a `u128`. `bracelet_count(6, 2)` is 13. The empty ring counts as one.

### prufer_encode

`prufer_encode(n: u64, edges: [u64], mut work: [u64], mut out: [u64]) -> () fails { Error }`

Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

**Inputs:** `n`, the number of vertices, at least 2. `edges`, a flat slice with exactly `n - 1` pairs. `work`, a mutable slice with at least `n` items (scratch space). `out`, a mutable slice with at least `n - 2` items.

**Result:** `out` holds the code, with `n - 2` numbers. `prufer_encode(4, &[0, 1, 1, 2, 1, 3], &mut work, &mut out)` gives `[1, 1]`. Items of `out` after the code do not change.

### prufer_decode

`prufer_decode(code: [u64], mut work: [u64], mut out: [u64]) -> () fails { Error }`

Turns a Pruefer code back into the edges of the labelled tree that it describes.

**Inputs:** `code`, a slice with `m` numbers, each below `m + 2`. `work`, a mutable slice with at least `m + 2` items (scratch space). `out`, a mutable slice with at least `2 * (m + 1)` items.

**Result:** `out` holds the edge pairs of a tree on `m + 2` vertices. `prufer_decode(&[1, 1], &mut work, &mut out)` gives `[0, 1, 2, 1, 1, 3]`, which are the edges `0-1`, `2-1` and `1-3`. The empty code gives `[0, 1]`.

Not in this language: `_ratio`, `_i64`, `_u` and `_propagate` number forms need the shared number types as a Blood package. No other public Rust function is absent.

## Release notes

Version 0.1.0 is the first native Blood package. It includes permutation
arithmetic, subsets, Gray codes, partitions, necklaces, bracelets and trees.
The gate checks native tests, compares results with a Rust text table, and runs
this page's example. It also checks each public Rust function against this port.
See [COMPILER-BUGS.md](COMPILER-BUGS.md) for compiler faults and their workarounds.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
