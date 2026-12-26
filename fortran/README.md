# ricemath-combinatorics for Fortran

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

This library numbers, lists and counts orderings, subsets, set partitions,
integer partitions, rings of beads and labelled trees. It also converts Gray codes.
It uses exact whole numbers. The Fortran module calls the C library.
It needs a Fortran 2018 compiler with `iso_c_binding`, fpm, Rust and Cargo.
The package is not published.

## Install

Build from the full source checkout. These commands need no network.
Run them from the repository root. The link flags below work with gfortran
on Linux and macOS. Keep the shared C library in this location when you run.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
fpm test --directory fortran --compiler gfortran \
  --flag "-L$PWD/target/release -Wl,-rpath,$PWD/target/release"
fpm install --directory fortran --compiler gfortran \
  --prefix "$PWD/target/fortran" \
  --flag "-L$PWD/target/release -Wl,-rpath,$PWD/target/release"
```

The install prefix receives the Fortran module and library. The C library is
built separately in `target/release`. Compile the module with the same compiler
as your program. Link your program with the C library too.
You can also use this folder as a local fpm dependency:

```toml
[dependencies]
ricemath-combinatorics = { path = "../ricemath-combinatorics/fortran" }
```

Set the link search path and runtime path to the full `target/release` path
when you build your program. The module has no Fortran package dependencies.

## Complete example

Save this as an fpm program. This example is also in `example/rank.f90`.

```fortran
program rank_example
  use, intrinsic :: iso_c_binding
  use ricemath_combinatorics
  implicit none
  integer(c_size_t) :: p(3) = [2_c_size_t, 0_c_size_t, 1_c_size_t]
  type(rm_u128) :: rank
  type(rm_detail) :: detail
  integer(c_int32_t) :: status

  status = permutation_rank(p, size(p, kind=c_size_t), rank, detail)
  if (status == RM_OK) then
    print '(A,I0)', 'rank = ', rank%lo
  else
    print '(A,I0)', 'error status = ', status
  end if
end program
```

From the repository root, run:

```sh
fpm run --directory fortran --compiler gfortran --example rank \
  --flag "-L$PWD/target/release -Wl,-rpath,$PWD/target/release"
```

Output:

```text
rank = 4
```

## Types and buffers

All inputs, ranks, lengths, counts, labels and positions have no physical unit.
Labels, ranks and returned positions start at zero, even when a Fortran array
starts at one. Array lengths count elements, not bytes.

Use `integer(c_size_t)` for lengths, labels and index arrays.
These values must be nonnegative and fit that Fortran kind.
Use `integer(c_int64_t)` for Gray codes and the items of `next_permutation`
and `least_rotation`. Use `integer(c_int32_t)` for status and boolean outputs.
A boolean output is one for true and zero for false.
Use kind suffixes on scalar inputs, such as `3_c_size_t`.
Pass lengths by value. Pass arrays, outputs and error details by reference.

`type(rm_u128)` has `lo` and `hi` fields of `integer(c_int64_t)`.
They hold unsigned bits. Its value is `unsigned(hi) * 2**64 + unsigned(lo)`.
Fortran integers are signed. A negative field represents a set high bit;
it is not a negative rank. Use bit operations to handle these fields.
The same rule applies to unsigned 64-bit Gray codes and items.
Do not use signed comparisons or overflowing signed arithmetic on these bits.
For a small rank, use `rm_u128(rank_lo, 0_c_int64_t)`.

The caller owns each buffer and gives its true length. Use contiguous arrays.
Output and work buffers must not overlap each other or the input arrays.
For an empty input, pass a zero-length array and a length of zero.
The module does not allocate buffers or check their actual sizes.
A wrong length or an invalid address can corrupt memory. Status codes cannot
report those caller errors. Each output must be a writable variable.
Do not use function results until the status is `RM_OK`.

A permutation contains each label from zero through n - 1 once. Its length
is at most 34 for rank and unrank. A subset has strictly rising labels below n.
A restricted growth string starts at zero. Each later label is at most one
plus the largest earlier label. Set partitions have at most 25 items.

## Errors

Each function returns a status. It does not stop the process.
The final argument is `type(rm_detail)`. It is required in this module.
On error, `detail%kind` holds the status. `detail%name` and `detail%reason`
are arrays of C characters, terminated by `c_null_char`.
Read their characters only up to that terminator. They name the argument
and explain its rule. On success, the detail is unchanged; do not read it.

| Constant | Value | Meaning |
|---|---|---|
| `RM_OK` | 0 | Success |
| `RM_INVALID_INPUT` | 1 | An input breaks a rule |
| `RM_LENGTH` | 2 | A buffer is too short or lengths do not match |
| `RM_OVERFLOW` | 3 | A result does not fit |
| `RM_NULL_POINTER` | 4 | A required C pointer is null |
| `RM_INTERNAL` | 5 | An internal failure |

For example, pass `[0_c_size_t, 0_c_size_t]` to `permutation_rank`.
It returns `RM_INVALID_INPUT`. You can read the detail and make another call.
Error calls leave result buffers unchanged. Scratch buffers may change.
Never read an output that has no value from an earlier successful call.

## Functions

Names match the C header with the `rm_combinatorics_` prefix removed.
Every signature below returns `integer(c_int32_t)` status.
The last two arguments usually give a result and the error detail.
The full argument order is shown for each call.

### permutation_rank

Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.

`status = permutation_rank(p, p_len, out, detail)`

Inputs: `p`, `p_len`: a permutation.

Result: `out`: 128-bit lexicographic rank.

### permutation_unrank

Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.

`status = permutation_unrank(rank, out, out_len, detail)`

Inputs: 128-bit `rank`; `out_len` is n.

Result: `out`: the permutation of that rank.

### next_permutation

Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.

`status = next_permutation(items, items_len, has_next, detail)`

Inputs: mutable `integer(c_int64_t)` items.

Result: Next lexicographic arrangement; `has_next` indicates a successor. The last arrangement resets to the first.

### inverse

Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.

`status = inverse(p, p_len, out, out_len, detail)`

Inputs: permutation `p`; `out_len` at least `p_len`.

Result: `out[p[i]] = i`.

### compose

Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.

`status = compose(p, p_len, q, q_len, out, out_len, detail)`

Inputs: permutations `p` and `q` of equal length; `out_len` at least `p_len`.

Result: `out[i] = p[q[i]]`.

### inversions

Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

`status = inversions(p, p_len, out, detail)`

Inputs: permutation `p`.

Result: `integer(c_int64_t)` count of pairs i < j with p[i] > p[j].

### is_even

Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

`status = is_even(p, p_len, out, detail)`

Inputs: permutation `p`.

Result: One if the inversion count is even, else zero.

### cycle_type

Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

`status = cycle_type(p, p_len, out, out_len, count, detail)`

Inputs: permutation `p`; `out_len` at least `p_len`.

Result: Cycle lengths in descending order; `count` is the number written.

### order

Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

`status = order(p, p_len, out, detail)`

Inputs: permutation `p`.

Result: 128-bit least positive power that gives the identity.

### combination_rank

Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.

`status = combination_rank(n, items, items_len, out, detail)`

Inputs: n and a subset `items`.

Result: 128-bit lexicographic rank.

### combination_unrank

Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.

`status = combination_unrank(n, rank, out, out_len, detail)`

Inputs: n, 128-bit `rank`; `out_len` is subset size.

Result: `out`: the subset of that rank.

### next_combination

Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.

`status = next_combination(n, items, items_len, has_next, detail)`

Inputs: n and mutable subset `items`.

Result: Next subset; `has_next` is zero at the last subset, which resets to the first.

### gray_encode

Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

`status = gray_encode(value, out, detail)`

Inputs: `uint64_t value`.

Result: `out = value XOR (value >> 1)`.

### gray_decode

Turns a Gray code back into the number it stands for.

`status = gray_decode(code, out, detail)`

Inputs: `uint64_t code`.

Result: Original binary value in `out`.

### set_partition_rank

Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.

`status = set_partition_rank(growth, growth_len, out, detail)`

Inputs: restricted growth string `growth`.

Result: 128-bit lexicographic rank.

### set_partition_unrank

Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

`status = set_partition_unrank(rank, out, out_len, detail)`

Inputs: 128-bit `rank`; `out_len` is set size.

Result: Restricted growth string in `out`.

### next_set_partition

Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

`status = next_set_partition(growth, growth_len, has_next, detail)`

Inputs: mutable restricted growth string.

Result: Next string; `has_next` is zero at the last string, which resets to all zeros.

### next_integer_partition

Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

`status = next_integer_partition(parts, parts_len, len, new_len, has_next, detail)`

Inputs: descending positive `parts`; `len` active entries; `parts_len` is capacity.

Result: Next descending partition; `has_next` indicates success and `new_len` gives its active size. At the last partition `new_len` stays unchanged.

### least_rotation

Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

`status = least_rotation(items, items_len, out, detail)`

Inputs: `uint64_t items`.

Result: Start index of the least lexicographic rotation; zero for empty input.

### next_necklace

Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

`status = next_necklace(k, items, items_len, has_next, detail)`

Inputs: positive alphabet size k; mutable least-rotation word `items` with labels below k.

Result: Next necklace; `has_next` is zero at the last word, which resets to all zeros.

### necklace_count

Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

`status = necklace_count(n, k, out, detail)`

Inputs: length n and positive alphabet size k.

Result: 128-bit count up to rotation.

### bracelet_count

Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

`status = bracelet_count(n, k, out, detail)`

Inputs: length n and positive alphabet size k.

Result: 128-bit count up to rotation and reflection.

### prufer_encode

Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

`status = prufer_encode(n, edges, edges_len, work, work_len, out, out_len, detail)`

Inputs: n at least 2; `edges` has 2(n - 1) labels as endpoint pairs; `work_len` at least n; `out_len` at least n - 2.

Result: Tree code in `out`; labels are below n.

### prufer_decode

Turns a Pruefer code back into the edges of the labelled tree that it describes.

`status = prufer_decode(code, code_len, work, work_len, out, out_len, detail)`

Inputs: `code` labels below n = `code_len + 2`; `work_len` at least n; `out_len` at least 2(n - 1).

Result: Tree edges as endpoint pairs in `out`.

For all `next_` calls, read `has_next` only after a successful status.
It is zero at the end. For integer partitions, reserve at least the sum of
the parts for a complete walk. Only the first `len` entries are active.
Read `new_len` only when `has_next` is one.
For trees, an edge is two adjacent labels in a flat array.
The order and direction of edge pairs do not change the tree.

## Release notes

Version 0.1.0 adds all 24 C functions through `iso_c_binding`.
It includes exact 128-bit fields, caller-owned buffers and error details.

[Source folder](https://github.com/ricemath/ricemath-combinatorics/tree/main/fortran).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
