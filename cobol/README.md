# ricemath-combinatorics for COBOL

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

This library numbers, lists and counts orderings, subsets, set partitions,
integer partitions, rings of beads and labelled trees. It also converts Gray codes.
It uses exact whole numbers. Your COBOL program calls the C library with `CALL`.
It needs GnuCOBOL 3.2 or later (`cobc`), Rust and Cargo. GnuCOBOL 3.1 is refused: it gives a wrong `permutation_rank` for 19 digits.
The package is not published.

## Install

Build from the full source checkout. These commands need no network.
Run them from the repository root.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
```

This writes the C library to `target/release`. Link your program with it.
The copybooks are in `cobol/copy`. Give that folder to `cobc` with `-I`.
Use static calls (`-fstatic-call`), so that each `CALL` is a direct C call.

```sh
cobc -x -fstatic-call -I cobol/copy my-program.cob -o target/release/my-program \
  -L target/release -lricemath_combinatorics_capi -Q '-Wl,-rpath,$ORIGIN'
```

The `-Q` option keeps the C library findable at run time when the program is
in `target/release`. Keep the shared library next to the program, or set
`LD_LIBRARY_PATH`. The helper `cobol/tools/build.sh <source> <output> [-j]`
runs this command with strict warnings. With `-j` it also runs the program.

The copybooks are:

| Copybook | Content |
|---|---|
| `rm-status.cpy` | The status codes `RM-OK` to `RM-INTERNAL` and the limits of the library |
| `rm-u128.cpy` | The 128-bit number: `:P:-LO` and `:P:-HI` |
| `rm-detail.cpy` | The error detail: `RM-DETAIL-KIND`, `RM-DETAIL-NAME`, `RM-DETAIL-REASON` |

Copy the 128-bit number once for each variable. `:P:` is the name that you choose:

```cobol
COPY "rm-u128.cpy" REPLACING ==:P:== BY ==RANK==.
```

## Complete example

This example is in `cobol/example/rank.cob`.

```cobol
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RANK-EXAMPLE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "rm-status.cpy".
       COPY "rm-detail.cpy".
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==RANK==.
       01 P-TABLE.
          05 P OCCURS 3 BINARY-DOUBLE UNSIGNED.
       01 P-LEN BINARY-DOUBLE UNSIGNED VALUE 3.
       01 STATUS-CODE BINARY-LONG.
       01 SHOWN PIC Z(19)9.
       PROCEDURE DIVISION.
           MOVE 2 TO P(1)
           MOVE 0 TO P(2)
           MOVE 1 TO P(3)
           CALL "rm_combinatorics_permutation_rank"
               USING P-TABLE BY VALUE P-LEN
                     BY REFERENCE RANK RM-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE = RM-OK
               MOVE RANK-LO TO SHOWN
               DISPLAY "rank = " FUNCTION TRIM(SHOWN)
           ELSE
               DISPLAY "error status = " STATUS-CODE
           END-IF
           STOP RUN.
```

From the repository root, run:

```sh
cobol/tools/build.sh cobol/example/rank.cob target/release/cobol-example -j
```

Output:

```text
rank = 4
```

## Types and buffers

All inputs, ranks, lengths, counts, labels and positions have no physical unit.
Labels, ranks and returned positions start at zero, even when a COBOL table
starts at one. Table lengths count items, not bytes.

Use `BINARY-DOUBLE UNSIGNED` for each length, label, index and Gray code.
It has the width of the C types `size_t` and `uint64_t` on a 64-bit system.
Use `BINARY-LONG` for the status and for each flag output.
A flag is one for true and zero for false.
There are no `double` or `float` values in this library, so no `COMP-2`
or `COMP-1` item is needed. No function takes a C callback, so no
`PROCEDURE-POINTER` is needed.

Pass each scalar `BY VALUE` from a data item of the exact type.
This covers every length, `n`, `k`, `value`, the Gray `code` and `rank`.
Pass each table, each output and the detail `BY REFERENCE`.
Do not pass a literal `BY VALUE`: its width is not the width of the C type.
In `prufer_decode` the `code` is a table, so it goes `BY REFERENCE`.

The C header passes `rank` as a 128-bit structure by value in
`permutation_unrank`, `combination_unrank` and `set_partition_unrank`.
In COBOL pass two `BY VALUE` items, `rank-lo` and then `rank-hi`.
This matches the C calling rules of 64-bit Linux and macOS (x86-64 and ARM).
On 64-bit Windows the C compiler passes the structure by address, so these
three functions cannot be called with `CALL` there. All other functions work.

`rm-u128.cpy` holds the number in two unsigned 64-bit fields:
the value is `HI * 2**64 + LO`. A small rank has `HI` equal to zero.

The caller owns each buffer and gives its true length. Use tables that do
not overlap. For an empty input, pass a table and a length of zero.
The library does not check the real size of a buffer. A wrong length can
corrupt memory, and no status can report that. Do not use a result until the
status is `RM-OK`.

A permutation contains each label from zero through n - 1 once. Its length
is at most 34 for rank and unrank. A subset has strictly rising labels below n.
A restricted growth string starts at zero. Each later label is at most one
plus the largest earlier label. Set partitions have at most 25 items.

## Errors

Each function returns a status. It does not stop the process.
The last argument is the error detail (`RM-DETAIL`). It is required.
After an error, `RM-DETAIL-KIND` holds the status. `RM-DETAIL-NAME` and
`RM-DETAIL-REASON` name the argument and explain its rule. Read each only up
to its first `LOW-VALUE` byte. On success the detail is unchanged; do not read it.

| Constant | Value | Meaning |
|---|---|---|
| `RM-OK` | 0 | Success |
| `RM-INVALID-INPUT` | 1 | An input breaks a rule |
| `RM-LENGTH` | 2 | A buffer is too short or lengths do not match |
| `RM-OVERFLOW` | 3 | A result does not fit |
| `RM-NULL-POINTER` | 4 | A required C pointer is null |
| `RM-INTERNAL` | 5 | An internal failure |

For example, pass the table `0 0` to `permutation_rank`.
It returns `RM-INVALID-INPUT`. Your program goes on, and you can read the
detail and make another call. Error calls leave result buffers unchanged.
Scratch buffers may change.

## Functions

Names match the C header with the `rm_combinatorics_` prefix.
Every call returns a `BINARY-LONG` status.
The last argument is the detail. The full argument order is shown for each call.
All 24 functions can be called with `CALL`.
Three of them (the unrank functions) cannot be called on 64-bit Windows.

### permutation_rank

Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.

`CALL "rm_combinatorics_permutation_rank" USING p p-len out detail RETURNING status`

Inputs: `p`, `p-len`: a permutation.

Result: `out`: 128-bit lexicographic rank.

### permutation_unrank

Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.

`CALL "rm_combinatorics_permutation_unrank" USING rank-lo rank-hi out out-len detail RETURNING status`

Inputs: 128-bit `rank`; `out-len` is n.

Result: `out`: the permutation of that rank.

### next_permutation

Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.

`CALL "rm_combinatorics_next_permutation" USING items items-len has-next detail RETURNING status`

Inputs: mutable `BINARY-DOUBLE UNSIGNED` items.

Result: Next lexicographic arrangement; `has-next` indicates a successor. The last arrangement resets to the first.

### inverse

Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.

`CALL "rm_combinatorics_inverse" USING p p-len out out-len detail RETURNING status`

Inputs: permutation `p`; `out-len` at least `p-len`.

Result: `out[p[i]] = i`.

### compose

Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.

`CALL "rm_combinatorics_compose" USING p p-len q q-len out out-len detail RETURNING status`

Inputs: permutations `p` and `q` of equal length; `out-len` at least `p-len`.

Result: `out[i] = p[q[i]]`.

### inversions

Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

`CALL "rm_combinatorics_inversions" USING p p-len out detail RETURNING status`

Inputs: permutation `p`.

Result: `BINARY-DOUBLE UNSIGNED` count of pairs i < j with p[i] > p[j].

### is_even

Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

`CALL "rm_combinatorics_is_even" USING p p-len out detail RETURNING status`

Inputs: permutation `p`.

Result: One if the inversion count is even, else zero.

### cycle_type

Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

`CALL "rm_combinatorics_cycle_type" USING p p-len out out-len count detail RETURNING status`

Inputs: permutation `p`; `out-len` at least `p-len`.

Result: Cycle lengths in descending order; `count` is the number written.

### order

Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

`CALL "rm_combinatorics_order" USING p p-len out detail RETURNING status`

Inputs: permutation `p`.

Result: 128-bit least positive power that gives the identity.

### combination_rank

Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.

`CALL "rm_combinatorics_combination_rank" USING n items items-len out detail RETURNING status`

Inputs: n and a subset `items`.

Result: 128-bit lexicographic rank.

### combination_unrank

Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.

`CALL "rm_combinatorics_combination_unrank" USING n rank-lo rank-hi out out-len detail RETURNING status`

Inputs: n, 128-bit `rank`; `out-len` is subset size.

Result: `out`: the subset of that rank.

### next_combination

Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.

`CALL "rm_combinatorics_next_combination" USING n items items-len has-next detail RETURNING status`

Inputs: n and mutable subset `items`.

Result: Next subset; `has-next` is zero at the last subset, which resets to the first.

### gray_encode

Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

`CALL "rm_combinatorics_gray_encode" USING value out detail RETURNING status`

Inputs: `uint64_t value`.

Result: `out = value XOR (value >> 1)`.

### gray_decode

Turns a Gray code back into the number it stands for.

`CALL "rm_combinatorics_gray_decode" USING code out detail RETURNING status`

Inputs: `uint64_t code`.

Result: Original binary value in `out`.

### set_partition_rank

Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.

`CALL "rm_combinatorics_set_partition_rank" USING growth growth-len out detail RETURNING status`

Inputs: restricted growth string `growth`.

Result: 128-bit lexicographic rank.

### set_partition_unrank

Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

`CALL "rm_combinatorics_set_partition_unrank" USING rank-lo rank-hi out out-len detail RETURNING status`

Inputs: 128-bit `rank`; `out-len` is set size.

Result: Restricted growth string in `out`.

### next_set_partition

Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

`CALL "rm_combinatorics_next_set_partition" USING growth growth-len has-next detail RETURNING status`

Inputs: mutable restricted growth string.

Result: Next string; `has-next` is zero at the last string, which resets to all zeros.

### next_integer_partition

Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

`CALL "rm_combinatorics_next_integer_partition" USING parts parts-len len new-len has-next detail RETURNING status`

Inputs: descending positive `parts`; `len` active entries; `parts-len` is capacity.

Result: Next descending partition; `has-next` indicates success and `new-len` gives its active size. At the last partition `new-len` stays unchanged.

### least_rotation

Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

`CALL "rm_combinatorics_least_rotation" USING items items-len out detail RETURNING status`

Inputs: `uint64_t items`.

Result: Start index of the least lexicographic rotation; zero for empty input.

### next_necklace

Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

`CALL "rm_combinatorics_next_necklace" USING k items items-len has-next detail RETURNING status`

Inputs: positive alphabet size k; mutable least-rotation word `items` with labels below k.

Result: Next necklace; `has-next` is zero at the last word, which resets to all zeros.

### necklace_count

Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

`CALL "rm_combinatorics_necklace_count" USING n k out detail RETURNING status`

Inputs: length n and positive alphabet size k.

Result: 128-bit count up to rotation.

### bracelet_count

Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

`CALL "rm_combinatorics_bracelet_count" USING n k out detail RETURNING status`

Inputs: length n and positive alphabet size k.

Result: 128-bit count up to rotation and reflection.

### prufer_encode

Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

`CALL "rm_combinatorics_prufer_encode" USING n edges edges-len work work-len out out-len detail RETURNING status`

Inputs: n at least 2; `edges` has 2(n - 1) labels as endpoint pairs; `work-len` at least n; `out-len` at least n - 2.

Result: Tree code in `out`; labels are below n.

### prufer_decode

Turns a Pruefer code back into the edges of the labelled tree that it describes.

`CALL "rm_combinatorics_prufer_decode" USING code code-len work work-len out out-len detail RETURNING status`

Inputs: `code` labels below n = `code-len + 2`; `work-len` at least n; `out-len` at least 2(n - 1).

Result: Tree edges as endpoint pairs in `out`.

For all `next_` calls, read `has-next` only after a successful status.
It is zero at the end. For integer partitions, reserve at least the sum of
the parts for a complete walk. Only the first `len` entries are active.
Read `new-len` only when `has-next` is one.
For trees, an edge is two adjacent labels in a flat array.
The order and direction of edge pairs do not change the tree.

## Release notes

Version 0.1.0 adds all 24 C functions for GnuCOBOL.
It includes copybooks, exact 128-bit fields, caller-owned buffers and error details.

[Source folder](https://github.com/ricemath/ricemath-combinatorics/tree/main/cobol).

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
