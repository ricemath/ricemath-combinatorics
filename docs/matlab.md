# MATLAB and Octave functions

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

This library numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. Each MATLAB or Octave function calls the C library, so the numbers are the same as in every other language. See [the function guide](pages/functions.md) for the ideas behind each function.

## Install

The package is not published. You build it from this repository.

**Build with Octave** (Octave 8 or later, with `mkoctfile`). Run these commands in the repository folder:

```sh
cargo build --release -p ricemath-combinatorics-capi
mkdir -p target/matlab
mkoctfile --mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_combinatorics_capi.a -ldl -lpthread -lm -o target/matlab/ricemath_combinatorics_mex.mex
```

To use the functions at once, add the folders to the path:

```matlab
addpath('matlab/src', 'matlab/generated', 'target/matlab');
```

To install a package, build the tarball and install it. `build_pkg` writes `ricemath-combinatorics-<version>.tar.gz` in the folder that you give. It writes nothing into the repository.

```matlab
addpath('matlab/pkg');
build_pkg('target/pkg', 'target/matlab/ricemath_combinatorics_mex.mex');
pkg install target/pkg/ricemath-combinatorics-0.1.0.tar.gz
pkg load ricemath-combinatorics
```

**Build with MATLAB:** use the `mex` command with the same sources and the static library:

```matlab
mex -Icapi/include -Imatlab/src -Imatlab/generated matlab/src/mex_core.c target/release/libricemath_combinatorics_capi.a -output ricemath_combinatorics_mex
```

The gate does not run this step, because it needs a MATLAB licence. The `checkcode` check is a step for the owner.

## Quick start

```matlab
ricemath.combinatorics.gray_encode(5)
[result, err] = ricemath.combinatorics.necklace_count(3, 0);
```

The first call prints:

```text
ans = 7
```

The second call does not throw. `result` is empty and `err.kind_name` is `invalid_input`.

## Functions

All functions are in the package `ricemath.combinatorics`. Each input is a `double` that holds a whole number. Scalar inputs broadcast over array inputs.

| Function | C export | Call | Result |
|---|---|---|---|
| [`gray_encode`](#gray_encode) | `ricemath_combinatorics_gray_encode` | `[result, err] = ricemath.combinatorics.gray_encode(value)` | uint64 array, same shape as the input. |
| [`gray_decode`](#gray_decode) | `ricemath_combinatorics_gray_decode` | `[result, err] = ricemath.combinatorics.gray_decode(code)` | uint64 array, same shape as the input. |
| [`necklace_count`](#necklace_count) | `ricemath_combinatorics_necklace_count` | `[result, err] = ricemath.combinatorics.necklace_count(n, k)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`bracelet_count`](#bracelet_count) | `ricemath_combinatorics_bracelet_count` | `[result, err] = ricemath.combinatorics.bracelet_count(n, k)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`permutation_rank`](#permutation_rank) | `ricemath_combinatorics_permutation_rank` | `[result, err] = ricemath.combinatorics.permutation_rank(p)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`permutation_unrank`](#permutation_unrank) | `ricemath_combinatorics_permutation_unrank` | `[result, err] = ricemath.combinatorics.permutation_unrank(rank, n)` | uint64 column vector |
| [`next_permutation`](#next_permutation) | `ricemath_combinatorics_next_permutation` | `[items, has_next, err] = ricemath.combinatorics.next_permutation(items)` | next value and `has_next` |
| [`inverse`](#inverse) | `ricemath_combinatorics_inverse` | `[result, err] = ricemath.combinatorics.inverse(p)` | uint64 column vector |
| [`compose`](#compose) | `ricemath_combinatorics_compose` | `[result, err] = ricemath.combinatorics.compose(p, q)` | uint64 column vector |
| [`inversions`](#inversions) | `ricemath_combinatorics_inversions` | `[result, err] = ricemath.combinatorics.inversions(p)` | uint64 scalar. |
| [`is_even`](#is_even) | `ricemath_combinatorics_is_even` | `[result, err] = ricemath.combinatorics.is_even(p)` | int32: 1 if even, 0 if odd. |
| [`cycle_type`](#cycle_type) | `ricemath_combinatorics_cycle_type` | `[result, err] = ricemath.combinatorics.cycle_type(p)` | uint64 column vector |
| [`order`](#order) | `ricemath_combinatorics_order` | `[result, err] = ricemath.combinatorics.order(p)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`combination_rank`](#combination_rank) | `ricemath_combinatorics_combination_rank` | `[result, err] = ricemath.combinatorics.combination_rank(n, items)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`combination_unrank`](#combination_unrank) | `ricemath_combinatorics_combination_unrank` | `[result, err] = ricemath.combinatorics.combination_unrank(n, rank, k)` | uint64 column vector |
| [`next_combination`](#next_combination) | `ricemath_combinatorics_next_combination` | `[items, has_next, err] = ricemath.combinatorics.next_combination(n, items)` | next value and `has_next` |
| [`set_partition_rank`](#set_partition_rank) | `ricemath_combinatorics_set_partition_rank` | `[result, err] = ricemath.combinatorics.set_partition_rank(growth)` | struct with uint64 fields lo and hi: value = hi * 2^64 + lo |
| [`set_partition_unrank`](#set_partition_unrank) | `ricemath_combinatorics_set_partition_unrank` | `[result, err] = ricemath.combinatorics.set_partition_unrank(rank, n)` | uint64 column vector |
| [`next_set_partition`](#next_set_partition) | `ricemath_combinatorics_next_set_partition` | `[growth, has_next, err] = ricemath.combinatorics.next_set_partition(growth)` | next value and `has_next` |
| [`next_integer_partition`](#next_integer_partition) | `ricemath_combinatorics_next_integer_partition` | `[parts, has_next, err] = ricemath.combinatorics.next_integer_partition(parts)` | next value and `has_next` |
| [`least_rotation`](#least_rotation) | `ricemath_combinatorics_least_rotation` | `[result, err] = ricemath.combinatorics.least_rotation(items)` | uint64: the start index, counted from 0. |
| [`next_necklace`](#next_necklace) | `ricemath_combinatorics_next_necklace` | `[items, has_next, err] = ricemath.combinatorics.next_necklace(k, items)` | next value and `has_next` |
| [`prufer_encode`](#prufer_encode) | `ricemath_combinatorics_prufer_encode` | `[result, err] = ricemath.combinatorics.prufer_encode(n, edges)` | uint64 column vector |
| [`prufer_decode`](#prufer_decode) | `ricemath_combinatorics_prufer_decode` | `[result, err] = ricemath.combinatorics.prufer_decode(code)` | uint64 column vector |
| `version` | none | `ricemath.combinatorics.version()` | character vector |

### `gray_encode`

**In plain words:** Turn a number into its Gray code.

**Call:** `ricemath.combinatorics.gray_encode(value)`. For the error form write `[result, err] = ricemath.combinatorics.gray_encode(value)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `value` | whole number | none | The number to encode. | 0 to 2^64 - 1 |

**Result:** uint64 array, same shape as the input.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `value` is negative or not whole. | Pass a whole number of 0 or more. |

**Example:**

```matlab
ricemath.combinatorics.gray_encode(5)
```

```text
ans = 7
```

**Method:** Exclusive or of the value and the value shifted right by one bit.

### `gray_decode`

**In plain words:** Turn a Gray code back into the number.

**Call:** `ricemath.combinatorics.gray_decode(code)`. For the error form write `[result, err] = ricemath.combinatorics.gray_decode(code)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `code` | whole number | none | The Gray code. | 0 to 2^64 - 1 |

**Result:** uint64 array, same shape as the input.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `code` is negative or not whole. | Pass a whole number of 0 or more. |

**Example:**

```matlab
ricemath.combinatorics.gray_decode(7)
```

```text
ans = 5
```

**Method:** Prefix exclusive or of the bits of the code.

### `necklace_count`

**In plain words:** Count the necklaces of n beads in k colours (turning allowed).

**Call:** `ricemath.combinatorics.necklace_count(n, k)`. For the error form write `[result, err] = ricemath.combinatorics.necklace_count(n, k)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Number of beads. | 0 to 2^64 - 1 |
| `k` | whole number | none | Number of colours. | 1 or more |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `k` is 0, or the count does not fit in 128 bits. | Use at least one colour, and a smaller n or k. |

**Example:**

```matlab
ricemath.combinatorics.necklace_count(6, 2)
```

```text
ans =

  scalar structure containing the fields:

    lo = 14
    hi = 0
```

**Method:** Sum over the divisors of n with Euler's totient, divided by n.

### `bracelet_count`

**In plain words:** Count the bracelets of n beads in k colours (turning and flipping allowed).

**Call:** `ricemath.combinatorics.bracelet_count(n, k)`. For the error form write `[result, err] = ricemath.combinatorics.bracelet_count(n, k)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Number of beads. | 0 to 2^64 - 1 |
| `k` | whole number | none | Number of colours. | 1 or more |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `k` is 0, or the count does not fit in 128 bits. | Use at least one colour, and a smaller n or k. |

**Example:**

```matlab
ricemath.combinatorics.bracelet_count(6, 2)
```

```text
ans =

  scalar structure containing the fields:

    lo = 13
    hi = 0
```

**Method:** Average of the necklace count and the count of necklaces that a flip keeps.

### `permutation_rank`

**In plain words:** Give the place of a permutation of 0..n-1 in dictionary order.

**Call:** `ricemath.combinatorics.permutation_rank(p)`. For the error form write `[result, err] = ricemath.combinatorics.permutation_rank(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.permutation_rank([2 0 1])
```

```text
ans =

  scalar structure containing the fields:

    lo = 4
    hi = 0
```

**Method:** Factorial number system (Lehmer code).

### `permutation_unrank`

**In plain words:** Build the permutation of 0..n-1 at a given place.

**Call:** `ricemath.combinatorics.permutation_unrank(rank, n)`. For the error form write `[result, err] = ricemath.combinatorics.permutation_unrank(rank, n)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `rank` | whole number or struct (lo, hi) | none | The place, counted from 0. | less than n! |
| `n` | whole number | none | Length of the permutation. | 0 to 2^64 - 1 |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `rank` is not less than n!. | Use a smaller rank. |

**Example:**

```matlab
ricemath.combinatorics.permutation_unrank(4, 3)
```

```text
ans =

  2
  0
  1
```

**Method:** Factorial number system (Lehmer code).

### `next_permutation`

**In plain words:** Step to the next permutation in dictionary order.

**Call:** `ricemath.combinatorics.next_permutation(items)`. For the error form write `[items, has_next, err] = ricemath.combinatorics.next_permutation(items)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `items` | vector of whole numbers | none | The current items; repeats are allowed. | any length |

**Result:** `items`: the next items (uint64 column). `has_next`: int32, 0 at the last one.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `items` has too many entries. | Use fewer items. |

**Example:**

```matlab
[items, has_next] = ricemath.combinatorics.next_permutation([1 1 2])
```

```text
items =

  1
  2
  1

has_next = 1
```

**Method:** Find the longest falling tail, swap, reverse.

### `inverse`

**In plain words:** Give the inverse of a permutation.

**Call:** `ricemath.combinatorics.inverse(p)`. For the error form write `[result, err] = ricemath.combinatorics.inverse(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.inverse([2 0 1])
```

```text
ans =

  1
  2
  0
```

**Method:** Place i at position p(i).

### `compose`

**In plain words:** Apply two permutations, one after the other.

**Call:** `ricemath.combinatorics.compose(p, q)`. For the error form write `[result, err] = ricemath.combinatorics.compose(p, q)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | First permutation. | same length as q |
| `q` | vector of whole numbers | none | Second permutation. | same length as p |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` or `q` is not a permutation, or they differ in length. | Pass two permutations of the same length. |

**Example:**

```matlab
ricemath.combinatorics.compose([1 2 0], [2 0 1])
```

```text
ans =

  0
  1
  2
```

**Method:** Result(i) is p(q(i)).

### `inversions`

**In plain words:** Count the pairs that are out of order.

**Call:** `ricemath.combinatorics.inversions(p)`. For the error form write `[result, err] = ricemath.combinatorics.inversions(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** uint64 scalar.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.inversions([2 0 1])
```

```text
ans = 2
```

**Method:** Count the pairs i < j with p(i) > p(j).

### `is_even`

**In plain words:** Tell if a permutation is even.

**Call:** `ricemath.combinatorics.is_even(p)`. For the error form write `[result, err] = ricemath.combinatorics.is_even(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** int32: 1 if even, 0 if odd.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.is_even([2 0 1])
```

```text
ans = 1
```

**Method:** Parity of the number of inversions.

### `cycle_type`

**In plain words:** List the cycle lengths of a permutation.

**Call:** `ricemath.combinatorics.cycle_type(p)`. For the error form write `[result, err] = ricemath.combinatorics.cycle_type(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.cycle_type([1 0 2])
```

```text
ans =

  2
  1
```

**Method:** Follow each cycle and count its length.

### `order`

**In plain words:** Give the order of a permutation: the least number of repeats that gives the identity.

**Call:** `ricemath.combinatorics.order(p)`. For the error form write `[result, err] = ricemath.combinatorics.order(p)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `p` | vector of whole numbers | none | A permutation of 0 to n-1. | each of 0 to n-1 one time |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `p` is not a permutation. Or the order does not fit in 128 bits. | Use each of 0 to n-1 one time. |

**Example:**

```matlab
ricemath.combinatorics.order([1 0 3 4 2])
```

```text
ans =

  scalar structure containing the fields:

    lo = 6
    hi = 0
```

**Method:** Least common multiple of the cycle lengths.

### `combination_rank`

**In plain words:** Give the place of a subset of 0..n-1 in dictionary order.

**Call:** `ricemath.combinatorics.combination_rank(n, items)`. For the error form write `[result, err] = ricemath.combinatorics.combination_rank(n, items)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Size of the full set. | 0 to 2^64 - 1 |
| `items` | vector of whole numbers | none | The subset, in rising order. | each below n |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `items` are not rising or are not below n. | Sort the items and keep them below n. |

**Example:**

```matlab
ricemath.combinatorics.combination_rank(5, [0 2 3])
```

```text
ans =

  scalar structure containing the fields:

    lo = 3
    hi = 0
```

**Method:** Sum of binomial coefficients (combinatorial number system).

### `combination_unrank`

**In plain words:** Build the subset of k items at a given place.

**Call:** `ricemath.combinatorics.combination_unrank(n, rank, k)`. For the error form write `[result, err] = ricemath.combinatorics.combination_unrank(n, rank, k)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Size of the full set. | 0 to 2^64 - 1 |
| `rank` | whole number or struct (lo, hi) | none | The place, counted from 0. | less than C(n, k) |
| `k` | whole number | none | Size of the subset. | at most n |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `k` is more than n, or `rank` is too large. | Use valid sizes and a smaller rank. |

**Example:**

```matlab
ricemath.combinatorics.combination_unrank(5, 4, 3)
```

```text
ans =

  0
  2
  4
```

**Method:** Combinatorial number system.

### `next_combination`

**In plain words:** Step to the next subset of the same size.

**Call:** `ricemath.combinatorics.next_combination(n, items)`. For the error form write `[items, has_next, err] = ricemath.combinatorics.next_combination(n, items)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Size of the full set. | 0 to 2^64 - 1 |
| `items` | vector of whole numbers | none | The current subset, in rising order. | each below n |

**Result:** `items`: the next subset (uint64 column). `has_next`: int32.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `items` are not rising or are not below n. | Sort the items and keep them below n. |

**Example:**

```matlab
[items, has_next] = ricemath.combinatorics.next_combination(5, [0 1 2])
```

```text
items =

  0
  1
  3

has_next = 1
```

**Method:** Move the last item that can move, and reset the items after it.

### `set_partition_rank`

**In plain words:** Give the place of a set partition (as a growth string) in order.

**Call:** `ricemath.combinatorics.set_partition_rank(growth)`. For the error form write `[result, err] = ricemath.combinatorics.set_partition_rank(growth)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `growth` | vector of whole numbers | none | Group number of each item. | first is 0, each at most one more than the largest before |

**Result:** struct with uint64 fields `lo` and `hi`: value = hi * 2^64 + lo

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `growth` is not a growth string. | Start with 0 and rise by at most 1. |

**Example:**

```matlab
ricemath.combinatorics.set_partition_rank([0 1 0 2])
```

```text
ans =

  scalar structure containing the fields:

    lo = 7
    hi = 0
```

**Method:** Count the growth strings that come before.

### `set_partition_unrank`

**In plain words:** Build the set partition at a given place.

**Call:** `ricemath.combinatorics.set_partition_unrank(rank, n)`. For the error form write `[result, err] = ricemath.combinatorics.set_partition_unrank(rank, n)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `rank` | whole number or struct (lo, hi) | none | The place, counted from 0. | less than the Bell number of n |
| `n` | whole number | none | Number of items. | 0 to 2^64 - 1 |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `rank` is too large. | Use a smaller rank. |

**Example:**

```matlab
ricemath.combinatorics.set_partition_unrank(5, 4)
```

```text
ans =

  0
  1
  0
  0
```

**Method:** Count the growth strings that come before.

### `next_set_partition`

**In plain words:** Step to the next set partition.

**Call:** `ricemath.combinatorics.next_set_partition(growth)`. For the error form write `[growth, has_next, err] = ricemath.combinatorics.next_set_partition(growth)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `growth` | vector of whole numbers | none | The current growth string. | first is 0, each at most one more than the largest before |

**Result:** `growth`: the next growth string (uint64 column). `has_next`: int32.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `growth` is not a growth string. | Start with 0 and rise by at most 1. |

**Example:**

```matlab
[growth, has_next] = ricemath.combinatorics.next_set_partition([0 1 0])
```

```text
growth =

  0
  1
  1

has_next = 1
```

**Method:** Raise the last item that can rise, and reset the items after it.

### `next_integer_partition`

**In plain words:** Step to the next integer partition of the same sum.

**Call:** `ricemath.combinatorics.next_integer_partition(parts)`. For the error form write `[parts, has_next, err] = ricemath.combinatorics.next_integer_partition(parts)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `parts` | vector of whole numbers | none | The current parts, largest first. | falling, all 1 or more |

**Result:** `parts`: the next parts (uint64 column). `has_next`: int32.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `parts` are not falling, or hold a 0. | Sort the parts from large to small, with no 0. |

**Example:**

```matlab
[parts, has_next] = ricemath.combinatorics.next_integer_partition([3 1])
```

```text
parts =

  2
  2

has_next = 1
```

**Method:** Reverse dictionary order of the parts.

### `least_rotation`

**In plain words:** Find the start of the smallest turn of a sequence.

**Call:** `ricemath.combinatorics.least_rotation(items)`. For the error form write `[result, err] = ricemath.combinatorics.least_rotation(items)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `items` | vector of whole numbers | none | The sequence. | any length |

**Result:** uint64: the start index, counted from 0.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | `items` has too many entries. | Use fewer items. |

**Example:**

```matlab
ricemath.combinatorics.least_rotation([2 0 1 0])
```

```text
ans = 1
```

**Method:** Booth's algorithm, in linear time.

### `next_necklace`

**In plain words:** Step to the next necklace of the same length.

**Call:** `ricemath.combinatorics.next_necklace(k, items)`. For the error form write `[items, has_next, err] = ricemath.combinatorics.next_necklace(k, items)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `k` | whole number | none | Number of colours. | 1 or more |
| `items` | vector of whole numbers | none | The current necklace. | each below k |

**Result:** `items`: the next necklace (uint64 column). `has_next`: int32.

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | An item is not below `k`, or `k` is 0. | Use items below k, and k of 1 or more. |

**Example:**

```matlab
[items, has_next] = ricemath.combinatorics.next_necklace(2, [0 0 1])
```

```text
items =

  0
  1
  1

has_next = 1
```

**Method:** Make the necklaces in dictionary order.

### `prufer_encode`

**In plain words:** Turn a labelled tree into its Pruefer code.

**Call:** `ricemath.combinatorics.prufer_encode(n, edges)`. For the error form write `[result, err] = ricemath.combinatorics.prufer_encode(n, edges)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `n` | whole number | none | Number of vertices. | 2 or more |
| `edges` | vector of whole numbers | none | The edges as pairs: u1 v1 u2 v2 ... | n - 1 pairs of values below n |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | The edges are not a tree on n vertices. | Give n - 1 edges that join all vertices. |

**Example:**

```matlab
ricemath.combinatorics.prufer_encode(4, [0 1 1 2 1 3])
```

```text
ans =

  1
  1
```

**Method:** Remove the smallest leaf n - 2 times and write down its neighbour.

### `prufer_decode`

**In plain words:** Turn a Pruefer code back into the edges of the tree.

**Call:** `ricemath.combinatorics.prufer_decode(code)`. For the error form write `[result, err] = ricemath.combinatorics.prufer_decode(code)`.

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
|---|---|---|---|---|
| `code` | vector of whole numbers | none | The Pruefer code. | each below its length plus 2 |

**Result:** uint64 column vector

**Errors:**

| Exception | Cause | Fix |
|---|---|---|
| `ricemath:combinatorics:invalid_input` (or `overflow`) | An entry is too large. | Keep each entry below the length plus 2. |

**Example:**

```matlab
ricemath.combinatorics.prufer_decode([1 1])
```

```text
ans =

  0
  1
  2
  1
  1
  3
```

**Method:** Join the smallest unused leaf to each code entry in turn.

### `version`

**In plain words:** Give the version of the library.

**Call:** `ricemath.combinatorics.version()`

**Inputs:** none.

**Result:** character vector, the version in `Cargo.toml`.

**Errors:** none.

**Example:**

```matlab
ricemath.combinatorics.version()
```

```text
ans = 0.1.0
```

**Method:** The MEX file returns the version of the build.

## Errors

With one output, an error throws an exception. The identifier is `ricemath:combinatorics:<kind>`, where kind is `invalid_input`, `length`, `overflow`, `null_pointer` or `internal`. The message holds the detail text of the C library.

With two outputs, the call does not throw on a C status. `result` is `[]` and `err` is a struct with the fields `status`, `kind_name`, `message`, `name` and `reason`. On success `err` is `[]`.

```matlab
try
    ricemath.combinatorics.necklace_count(3, 0);
catch e
    disp(e.identifier)
end
```

```text
ricemath:combinatorics:invalid_input
```

## Number types

Inputs are real arrays of whole numbers. Other real types convert to `double`. A `double` holds whole numbers exactly up to 2^53. For a larger rank, pass a struct with the `uint64` fields `lo` and `hi`. Results are `uint64`. A 128-bit result is a struct with `lo` and `hi`: value = hi * 2^64 + lo.

**Bits:** a result is the bit pattern of the C result. The tests compare bits with `typecast(value, 'uint8')`.

## Accuracy

Every number comes from the C library. No MATLAB code does any maths. Results are exact whole numbers. The tests compare them bit for bit with the Rust core on the fixtures of this repository.

## Release notes

Version 0.1.0: first build of the MATLAB and Octave functions.

## Help

Type `help ricemath.combinatorics.<name>` for a short help text.

## Technical notes

**Lint and tests.** The gate runs `miss_hit` (`mh_style`, `mh_lint`, `mh_metric --ci`) on `matlab/`, a strict C lint of `matlab/src/mex_core.c`, `tools/matlab/gen_mex.py --check` (the generated files match the C header), and `matlab/tests/run_tests.m`. That script runs every `matlab/tests/test_*.m` with Octave `%!test` blocks. The replay test compares every fixture row with the Rust core. The test `matlab/tests/test_docs.m` runs the example and compares its output with the text block below. The test `matlab/tests/test_pkg.m` builds the package and installs it in a temporary folder.

A lint exception has a reason: `%| pragma Justify(mh_metric, "<metric>", "<reason>");` or `% mh:ignore_style -- <reason>`.

## Example

```matlab
% EXAMPLE Typical calls of ricemath.combinatorics, with fixed output text.
%
%   Copyright (c) 2026 Kevin J. Rice

code = ricemath.combinatorics.gray_encode(5);
fprintf('gray_encode(5) = %.12g\n', double(code));
count = ricemath.combinatorics.necklace_count(6, 2);
fprintf('necklace_count(6, 2) = %.12g\n', double(count.lo));
rk = ricemath.combinatorics.permutation_rank([2 0 1]);
fprintf('permutation_rank([2 0 1]) = %.12g\n', double(rk.lo));
[items, has_next] = ricemath.combinatorics.next_permutation([1 1 2]);
fprintf('next_permutation([1 1 2]) = %s, has_next = %d\n', mat2str(double(items')), has_next);
cycles = ricemath.combinatorics.cycle_type([1 0 2]);
fprintf('cycle_type([1 0 2]) = %s\n', mat2str(double(cycles')));
[result, err] = ricemath.combinatorics.necklace_count(3, 0);
fprintf('error: status = %d, kind = %s, result empty = %d\n', ...
        err.status, err.kind_name, isempty(result));
```

<!-- expected output of matlab/examples/example.m -->

```text
gray_encode(5) = 7
necklace_count(6, 2) = 14
permutation_rank([2 0 1]) = 4
next_permutation([1 1 2]) = [1 2 1], has_next = 1
cycle_type([1 0 2]) = [2 1]
error: status = 1, kind = invalid_input, result empty = 1
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
