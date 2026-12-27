# C API

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

Build the library and link a C99 program:

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
cc -std=c99 -I capi/include capi/tests/example.c \
  target/release/libricemath_combinatorics_capi.a -ldl -lpthread -lm -o target/release/c-example
target/release/c-example
```

The crate also builds a shared library and an rlib.
The shared library has the short name `lib<name>.so` on Linux and `@rpath/lib<name>.dylib` on macOS, so a program finds it in a standard folder or through an rpath, not in the build folder.
Include `ricemath_combinatorics.h`. Generate the header with
`python3 -I tools/gen_capi.py`.

## Download a prebuilt archive

You do not need a Rust toolchain. A tag that starts with `v` or `c-v` builds the
archives and attaches them to the release, with `SHA256SUMS.txt`.

1. Download the archive for your platform and `SHA256SUMS.txt` from the release.
2. Check it: `sha256sum -c SHA256SUMS.txt --ignore-missing`.
3. Unpack it. It has `include/`, `lib/`, the licences and `NOTICE`.
4. Compile with `-I <dir>/include`, and link `-L <dir>/lib -lricemath_combinatorics_capi`.
   For the static library, give `lib/libricemath_combinatorics_capi.a`
   and add `-ldl -lpthread -lm` on Linux, or `-lm` on macOS.
5. At run time, put `lib/` on `LD_LIBRARY_PATH` (Linux) or `DYLD_LIBRARY_PATH` (macOS),
   or next to the program (Windows).

On Windows, link `ricemath_combinatorics_capi.dll.lib` and keep the DLL near the program.

Archives (shared and static library in each). Take the normal archive unless you know your processor:

| Archive | Target | Level | Format |
|---|---|---|---|
| `ricemath-combinatorics-capi-<version>-<target>` (normal, recommended) | each target below | baseline | `.tar.gz`, or `.zip` on Windows |
| Linux x86_64 | `x86_64-unknown-linux-gnu` | baseline | `.tar.gz` |
| Linux aarch64 | `aarch64-unknown-linux-gnu` | baseline | `.tar.gz` |
| macOS x86_64 | `x86_64-apple-darwin` | baseline | `.tar.gz` |
| macOS aarch64 | `aarch64-apple-darwin` | baseline | `.tar.gz` |
| Windows x86_64 | `x86_64-pc-windows-msvc` | baseline | `.zip` |
| Windows ARM64 | `aarch64-pc-windows-msvc` | baseline | `.zip` |
| `...-x86_64-unknown-linux-gnu-x86-64-v3` | Linux x86_64 | x86-64-v3 | `.tar.gz` |
| `...-x86_64-unknown-linux-gnu-x86-64-v4` | Linux x86_64 | x86-64-v4 | `.tar.gz` |
| `...-x86_64-pc-windows-msvc-x86-64-v3` | Windows x86_64 | x86-64-v3 | `.zip` |
| `...-x86_64-pc-windows-msvc-x86-64-v4` | Windows x86_64 | x86-64-v4 | `.zip` |

The level archives use `-C target-cpu=<level> -C target-feature=-fma`, so no fused
multiply-add changes a result bit. Each one gives the same results as the normal archive.
A level archive that the build runner could not run says `built and not run` in the release text.

To see the level of a processor on Linux, run `/lib64/ld-linux-x86-64.so.2 --help`.
It lists `x86-64-v3 (supported, searched)` and `x86-64-v4 (...)` when the processor has them.
A program stops on a processor below the level of its archive.

## Types and buffers

All function names start with `rm_combinatorics_`. Each returns an `int32_t`
status. The tables below omit the prefix. Counts, lengths, ranks, labels and
indices have no physical unit. Ranks and indices start at zero.

A slice uses a pointer and a length in elements. Lengths and labels use `size_t`.
A pointer may be null when its slice length is zero. Each other pointer must be
aligned and valid for its full length. Writable buffers must not overlap each
other or input buffers. Scalar output pointers must not be null.
The optional last `detail` pointer may be null.

`rm_combinatorics_u128` has two `uint64_t` fields, `lo` and `hi`.
Its value is `hi * 2^64 + lo`. Pass both fields for a rank input.
The generic Rust functions `next_permutation` and `least_rotation` use
`uint64_t` items in C. Boolean results use `int32_t`: zero is false, one is true.

The caller owns all buffers. The exports allocate no memory and use no
thread-local state. No Rust panic crosses the C boundary. An error leaves
result buffers unchanged. Work buffers are scratch space and may change.
Error text goes in the caller's fixed-size detail struct. There is no variable
text result in this API. `name[32]` and `reason[96]` include a final zero byte.

## Functions

A permutation of length n contains each label from zero through n - 1 once.
A subset contains strictly rising labels below n.
A restricted growth string starts at zero. Each later label is at most one
plus the largest earlier label. Set partitions support at most 25 items.

| Function | Inputs and buffer sizes | Result on success |
|---|---|---|
| `permutation_rank` | `p`, `p_len`: a permutation | `out`: 128-bit lexicographic rank |
| `permutation_unrank` | 128-bit `rank`; `out_len` is n | `out`: the permutation of that rank |
| `next_permutation` | mutable `uint64_t` items | Next lexicographic arrangement; `has_next` indicates a successor. The last arrangement resets to the first. |
| `inverse` | permutation `p`; `out_len` at least `p_len` | `out[p[i]] = i` |
| `compose` | permutations `p` and `q` of equal length; `out_len` at least `p_len` | `out[i] = p[q[i]]` |
| `inversions` | permutation `p` | `uint64_t` count of pairs i < j with p[i] > p[j] |
| `is_even` | permutation `p` | One if the inversion count is even, else zero |
| `cycle_type` | permutation `p`; `out_len` at least `p_len` | Cycle lengths in descending order; `count` is the number written |
| `order` | permutation `p` | 128-bit least positive power that gives the identity |
| `combination_rank` | n and a subset `items` | 128-bit lexicographic rank |
| `combination_unrank` | n, 128-bit `rank`; `out_len` is subset size | `out`: the subset of that rank |
| `next_combination` | n and mutable subset `items` | Next subset; `has_next` is zero at the last subset, which resets to the first |
| `gray_encode` | `uint64_t value` | `out = value XOR (value >> 1)` |
| `gray_decode` | `uint64_t code` | Original binary value in `out` |
| `set_partition_rank` | restricted growth string `growth` | 128-bit lexicographic rank |
| `set_partition_unrank` | 128-bit `rank`; `out_len` is set size | Restricted growth string in `out` |
| `next_set_partition` | mutable restricted growth string | Next string; `has_next` is zero at the last string, which resets to all zeros |
| `next_integer_partition` | descending positive `parts`; `len` active entries; `parts_len` is capacity | Next descending partition; `has_next` indicates success and `new_len` gives its active size. At the last partition `new_len` stays unchanged. |
| `least_rotation` | `uint64_t items` | Start index of the least lexicographic rotation; zero for empty input |
| `next_necklace` | positive alphabet size k; mutable least-rotation word `items` with labels below k | Next necklace; `has_next` is zero at the last word, which resets to all zeros |
| `necklace_count` | length n and positive alphabet size k | 128-bit count up to rotation |
| `bracelet_count` | length n and positive alphabet size k | 128-bit count up to rotation and reflection |
| `prufer_encode` | n at least 2; `edges` has 2(n - 1) labels as endpoint pairs; `work_len` at least n; `out_len` at least n - 2 | Tree code in `out`; labels are below n |
| `prufer_decode` | `code` labels below n = `code_len + 2`; `work_len` at least n; `out_len` at least 2(n - 1) | Tree edges as endpoint pairs in `out` |

## Errors

Every function can reject a null required pointer. Input rules and buffer sizes
are in the table above. Rank inputs must be in the range for the object size.

| Status | Macro suffix | Meaning |
|---|---|---|
| 0 | `OK` | Success. The detail struct is unchanged. |
| 1 | `INVALID_INPUT` | An input breaks a rule. |
| 2 | `LENGTH` | A buffer is too short or lengths do not match. |
| 3 | `OVERFLOW` | A result or count does not fit. |
| 4 | `NULL_POINTER` | A required pointer is null. |
| 5 | `INTERNAL` | An internal failure or caught panic. |

The full macro prefix is `RM_COMBINATORICS_`. On failure, a non-null detail
receives the status in `kind`, the argument or function in `name`, and the rule
in `reason`. Invalid addresses and overlapping buffers break the caller
contract; a status cannot report them.

## Complete example

```c
/* The complete example of docs/c-api.md. */
#include <stdio.h>

#include "ricemath_combinatorics.h"

int main(void) {
    const size_t perm[4] = {2, 0, 3, 1};
    size_t inv[4] = {0, 0, 0, 0};
    rm_combinatorics_u128 rank = {0, 0};
    rm_combinatorics_u128 count = {0, 0};
    rm_combinatorics_detail detail;
    int32_t status;

    status = rm_combinatorics_permutation_rank(perm, 4, &rank, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("rank = %llu\n", (unsigned long long)rank.lo);

    status = rm_combinatorics_inverse(perm, 4, inv, 4, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("inverse = %zu %zu %zu %zu\n", inv[0], inv[1], inv[2], inv[3]);

    status = rm_combinatorics_necklace_count(6, 3, &count, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("necklaces(6, 3) = %llu\n", (unsigned long long)count.lo);

    status = rm_combinatorics_inverse(perm, 4, inv, 2, &detail);
    (void)printf("status = %d, kind = %d, argument = %s, reason = %s\n", (int)status,
                 (int)detail.kind, detail.name, detail.reason);
    return 0;
}
```

Output:

```text
rank = 13
inverse = 1 3 0 2
necklaces(6, 3) = 130
status = 2, kind = 2, argument = out, reason = length 2, expected 4
```

## Fixture results file

The program `wasm/examples/fixture_results.rs` prints the results of the Rust core for every row of `tests/fixtures/values.tsv`. Run it from the repository root:
`cargo run --offline --locked --quiet -p ricemath-combinatorics-wasm --example fixture_results`.
The replay tests of the other languages compare their results with this file.

Each `R` line has eight fields, separated by tabs: `R`, type, function number, `name:case`, arguments, results, status, detail.

- The type is `f64`, `f32`, or `text` for a function with text or integers only.
- The function number is the position of the name in the sorted list of function names of the fixture file, from 0.
- The case is the line number of the fixture row, because the fixture file has no case names.
- Arguments and results are lists separated by commas. A floating-point number is its bits as 16 (`f64`) or 8 (`f32`) hexadecimal digits. An integer is `i` and its decimal digits. A text is `t` and its UTF-8 bytes as hexadecimal digits. A complex number is two numbers. An empty list is `-`.
- A slice is `n` and its length, then its elements. A result that is a list of slices is `n` and the number of slices, then each slice.
- The status is the C status number (0 is success). The detail is the name of the detail field that the C function sets, or `-`.

The last line is `END` and the number of `R` lines. A fixture row that no public Rust function can run is named in the constant `EXCEPTIONS` of the program, with the reason. The list is empty now. The program ends with a failure status when a result differs from its fixture value.

## Release notes

This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

## Technical notes

The gate checks that the header matches the exports. The gate builds the complete example, runs it, and compares its output with this page.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
