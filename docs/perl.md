# Perl binding

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

The Perl module `Math::RiceMath::Combinatorics` numbers, lists and counts small collections of objects. It has the same 24 functions as the Rust library. See [the function guide](pages/functions.md) for plain words on each function.

## Install

- You need Perl 5.20 or newer and the module `FFI::Platypus` 2.00 or newer.
- The module is not on CPAN. Use it from a clone of the repository.
- Build the C library: `cargo build --release -p ricemath-combinatorics-capi`.
- Run Perl with `-Iperl/lib`. The module finds `target/release/libricemath_combinatorics_capi.so`. You can also set the variable `RICEMATH_COMBINATORICS_LIB` to the path of the library.
- To make a tarball: `cd perl && perl Makefile.PL && make dist`.

## Quick start

Success:

```perl
use Math::RiceMath::Combinatorics qw(gray_encode);
print gray_encode(5), "\n";
```

It prints `7`.

Error:

```perl
use Math::RiceMath::Combinatorics qw(inverse);
my $ok = eval { inverse( [ 0, 0 ], [ 0, 0 ] ); 1 };
print $@->kind_name, "\n" if !$ok;
```

It prints `INVALID_INPUT`.

## Functions

A permutation is an array ref of labels from 0. An `out` argument is an array ref that the function fills. Its length is the size of the output. A 128-bit result is a hash ref `{ lo => ..., hi => ... }`. Import a function by name from `Math::RiceMath::Combinatorics`.

| Function | Result |
| --- | --- |
| [`inverse`](#inverse) | The array ref `$out`, filled with the inverse. |
| [`compose`](#compose) | The array ref `$out`, filled with p[q[i]] for each i. |
| [`inversions`](#inversions) | An integer: the number of inversions. |
| [`is_even`](#is_even) | 1 for an even permutation, 0 for an odd one. |
| [`cycle_type`](#cycle_type) | An integer: the number of cycles. The first items of `$out` hold the lengths, largest first, and the rest of `$out` is cut off. |
| [`order`](#order) | A 128-bit hash ref `{ lo, hi }`. |
| [`combination_rank`](#combination_rank) | A 128-bit hash ref `{ lo, hi }`. |
| [`combination_unrank`](#combination_unrank) | The array ref `$out`, filled with the subset. |
| [`next_combination`](#next_combination) | 1 when it moved to a next subset. 0 at the last subset; `$items` is then the first subset. |
| [`gray_encode`](#gray_encode) | An integer: the Gray code. |
| [`gray_decode`](#gray_decode) | An integer: the number. |
| [`least_rotation`](#least_rotation) | An integer: the start index. |
| [`next_necklace`](#next_necklace) | 1 when it moved to a next necklace. 0 at the last one. |
| [`necklace_count`](#necklace_count) | A 128-bit hash ref `{ lo, hi }`. |
| [`bracelet_count`](#bracelet_count) | A 128-bit hash ref `{ lo, hi }`. |
| [`set_partition_rank`](#set_partition_rank) | A 128-bit hash ref `{ lo, hi }`. |
| [`set_partition_unrank`](#set_partition_unrank) | The array ref `$out`, filled with the growth string. |
| [`next_set_partition`](#next_set_partition) | 1 when it moved to the next one. 0 at the last one. |
| [`next_integer_partition`](#next_integer_partition) | The new number of parts, or undef at the last partition. |
| [`rank`](#rank) | A 128-bit hash ref `{ lo, hi }`. |
| [`unrank`](#unrank) | The array ref `$out`, filled with the permutation. |
| [`next_permutation`](#next_permutation) | 1 when it moved to the next one. 0 at the last one. |
| [`prufer_encode`](#prufer_encode) | The array ref `$out`, filled with the Pruefer code. |
| [`prufer_decode`](#prufer_decode) | The array ref `$out`, filled with a flat edge list. |

### `inverse`

**In plain words:** Find the permutation that undoes another permutation.

**Call:** `inverse( $p, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | A permutation of 0 to n-1 | Each label once |
| `out` | array ref | label | Array that the function fills | Right length for the result |

**Result:** The array ref `$out`, filled with the inverse.

**Errors:** InvalidInput if `$p` is not a permutation. Length if `$out` has a different length than `$p`.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(inverse);
print join( q{ }, @{ inverse( [ 2, 0, 3, 1 ], [ 0, 0, 0, 0 ] ) } ), "\n";
```

It prints:

```text
1 3 0 2
```

**Method:** The function sets out[p[i]] = i.

### `compose`

**In plain words:** Apply two permutations in a row.

**Call:** `compose( $p, $q, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | First permutation | Each label once |
| `q` | array ref | label | Second permutation | Same length as p |
| `out` | array ref | label | Array that the function fills | Right length for the result |

**Result:** The array ref `$out`, filled with p[q[i]] for each i.

**Errors:** InvalidInput if `$p` or `$q` is not a permutation. Length if the lengths differ.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(compose);
print join( q{ }, @{ compose( [ 1, 2, 0 ], [ 2, 1, 0 ], [ 0, 0, 0 ] ) } ), "\n";
```

It prints:

```text
0 2 1
```

**Method:** The function sets out[i] = p[q[i]].

### `inversions`

**In plain words:** Count the pairs of labels that are in the wrong order.

**Call:** `inversions( $p )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | A permutation of 0 to n-1 | Each label once |

**Result:** An integer: the number of inversions.

**Errors:** InvalidInput if `$p` is not a permutation.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(inversions);
print inversions( [ 2, 0, 3, 1 ] ), "\n";
```

It prints:

```text
3
```

**Method:** The function counts the pairs i < j with p[i] > p[j].

### `is_even`

**In plain words:** Tell if a permutation is even.

**Call:** `is_even( $p )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | A permutation of 0 to n-1 | Each label once |

**Result:** 1 for an even permutation, 0 for an odd one.

**Errors:** InvalidInput if `$p` is not a permutation.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(is_even);
print is_even( [ 1, 0, 2 ] ), "\n";
```

It prints:

```text
0
```

**Method:** The function uses the parity of the cycle count.

### `cycle_type`

**In plain words:** List the cycle lengths of a permutation.

**Call:** `cycle_type( $p, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | A permutation of 0 to n-1 | Each label once |
| `out` | array ref | label | Array that the function fills | Right length for the result |

**Result:** An integer: the number of cycles. The first items of `$out` hold the lengths, largest first, and the rest of `$out` is cut off.

**Errors:** InvalidInput if `$p` is not a permutation. Length if `$out` is shorter than `$p`.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(cycle_type);
my @cycles = ( 0, 0, 0, 0 );
my $count  = cycle_type( [ 1, 0, 3, 2 ], \@cycles );
print "$count: @cycles\n";
```

It prints:

```text
2: 2 2
```

**Method:** The function follows each cycle once.

### `order`

**In plain words:** Find how many times you apply a permutation to get back to the start.

**Call:** `order( $p )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | array ref | label | A permutation of 0 to n-1 | Each label once |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** InvalidInput if `$p` is not a permutation. Overflow if the result does not fit in 128 bits.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(order);
print order( [ 1, 2, 0, 4, 3 ] )->{lo}, "\n";
```

It prints:

```text
6
```

**Method:** The result is the least common multiple of the cycle lengths.

### `combination_rank`

**In plain words:** Find the place of a subset in the sorted list of all subsets of the same size.

**Call:** `combination_rank( $n, $items )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Size of the set 0 to n-1 | At least the size of items |
| `items` | array ref | label | Subset, in rising order | Labels below n |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** InvalidInput if the items are not a rising list below n. Overflow if the rank is too large.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(combination_rank);
print combination_rank( 5, [ 1, 3 ] )->{lo}, "\n";
```

It prints:

```text
5
```

**Method:** The function adds binomial coefficients in the combinatorial number system.

### `combination_unrank`

**In plain words:** Find the subset at a given place in the sorted list.

**Call:** `combination_unrank( $n, $rank, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Size of the set 0 to n-1 | Subset size at most n |
| `rank` | integer or hash ref | rank | A plain number, or `{ lo => ..., hi => ... }` for 128 bits | Less than the number of objects |
| `out` | array ref | label | Array that the function fills; its length is the subset size | At most n |

**Result:** The array ref `$out`, filled with the subset.

**Errors:** InvalidInput if the rank is too large.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(combination_unrank);
print join( q{ }, @{ combination_unrank( 5, 4, [ 0, 0 ] ) } ), "\n";
```

It prints:

```text
1 2
```

**Method:** The function removes the largest binomial coefficient at each step.

### `next_combination`

**In plain words:** Step to the next subset in sorted order.

**Call:** `next_combination( $n, $items )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Size of the set 0 to n-1 | At least the size of items |
| `items` | array ref | label | Subset in rising order; the function changes it | Labels below n |

**Result:** 1 when it moved to a next subset. 0 at the last subset; `$items` is then the first subset.

**Errors:** InvalidInput if the items are not a rising list below n.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(next_combination);
my @items = ( 0, 1 );
my $more  = next_combination( 4, \@items );
print "$more: @items\n";
```

It prints:

```text
1: 0 2
```

**Method:** The function raises the last item that can move, and resets the items after it.

### `gray_encode`

**In plain words:** Write a number as a Gray code, where each next number changes one bit.

**Call:** `gray_encode( $value )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | integer | none | Number to encode | 0 to 2^64 - 1 |

**Result:** An integer: the Gray code.

**Errors:** No error.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(gray_encode);
print gray_encode(5), "\n";
```

It prints:

```text
7
```

**Method:** The function computes value XOR (value >> 1).

### `gray_decode`

**In plain words:** Find the number of a Gray code.

**Call:** `gray_decode( $code )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `code` | integer | none | Gray code | 0 to 2^64 - 1 |

**Result:** An integer: the number.

**Errors:** No error.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(gray_decode);
print gray_decode(7), "\n";
```

It prints:

```text
5
```

**Method:** The function folds the bits with XOR from the top.

### `least_rotation`

**In plain words:** Find where the smallest rotation of a list starts.

**Call:** `least_rotation( $items )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `items` | array ref | none | List of non-negative integers | Not empty |

**Result:** An integer: the start index.

**Errors:** InvalidInput if the list is empty.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(least_rotation);
print least_rotation( [ 2, 0, 1, 0, 1 ] ), "\n";
```

It prints:

```text
1
```

**Method:** The function uses a linear-time minimal rotation search.

### `next_necklace`

**In plain words:** Step to the next necklace in sorted order.

**Call:** `next_necklace( $k, $items )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `k` | integer | count | Number of symbols | At least 1 |
| `items` | array ref | symbol | Necklace; the function changes it | Symbols below k |

**Result:** 1 when it moved to a next necklace. 0 at the last one.

**Errors:** InvalidInput if a symbol is k or more.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(next_necklace);
my @necklace = ( 0, 0, 1 );
my $more     = next_necklace( 2, \@necklace );
print "$more: @necklace\n";
```

It prints:

```text
1: 0 1 1
```

**Method:** The function uses the fixed-length necklace successor rule.

### `necklace_count`

**In plain words:** Count the necklaces of n beads in k colours.

**Call:** `necklace_count( $n, $k )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Beads | At least 1 |
| `k` | integer | count | Colours | At least 1 |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** Overflow if the count does not fit in 128 bits.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(necklace_count);
print necklace_count( 4, 2 )->{lo}, "\n";
```

It prints:

```text
6
```

**Method:** The function sums phi(d) * k^(n/d) over the divisors d of n, and divides by n.

### `bracelet_count`

**In plain words:** Count the bracelets of n beads in k colours. A bracelet can also flip over.

**Call:** `bracelet_count( $n, $k )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Beads | At least 1 |
| `k` | integer | count | Colours | At least 1 |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** Overflow if the count does not fit in 128 bits.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(bracelet_count);
print bracelet_count( 4, 2 )->{lo}, "\n";
```

It prints:

```text
6
```

**Method:** The function averages the necklace count and the reflection count.

### `set_partition_rank`

**In plain words:** Find the place of a set partition in the sorted list.

**Call:** `set_partition_rank( $growth )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `growth` | array ref | block | Restricted growth string | Starts at 0; each item at most 1 above the largest before it |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** InvalidInput if the string is not a restricted growth string.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(set_partition_rank);
print set_partition_rank( [ 0, 1, 0, 2 ] )->{lo}, "\n";
```

It prints:

```text
7
```

**Method:** The function counts the strings that come before it with Bell-like tables.

### `set_partition_unrank`

**In plain words:** Find the set partition at a given place.

**Call:** `set_partition_unrank( $rank, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `rank` | integer or hash ref | rank | A plain number, or `{ lo => ..., hi => ... }` for 128 bits | Less than the number of objects |
| `out` | array ref | block | Array that the function fills; its length is the set size | Not empty |

**Result:** The array ref `$out`, filled with the growth string.

**Errors:** InvalidInput if the rank is too large.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(set_partition_unrank);
print join( q{ }, @{ set_partition_unrank( 5, [ 0, 0, 0, 0 ] ) } ), "\n";
```

It prints:

```text
0 1 0 0
```

**Method:** The function is the inverse of `set_partition_rank`.

### `next_set_partition`

**In plain words:** Step to the next set partition in sorted order.

**Call:** `next_set_partition( $growth )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `growth` | array ref | block | Restricted growth string; the function changes it | Valid string |

**Result:** 1 when it moved to the next one. 0 at the last one.

**Errors:** InvalidInput if the string is not a restricted growth string.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(next_set_partition);
my @growth = ( 0, 1, 0, 2 );
my $more   = next_set_partition( \@growth );
print "$more: @growth\n";
```

It prints:

```text
1: 0 1 1 0
```

**Method:** The function raises the last item that can grow.

### `next_integer_partition`

**In plain words:** Step to the next way to write a number as a sum.

**Call:** `next_integer_partition( $parts, $len )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `parts` | array ref | none | Parts in falling order, then zeros; length equals the number; the function changes it | Valid partition |
| `len` | integer | count | Number of parts in use | At most the number |

**Result:** The new number of parts, or undef at the last partition.

**Errors:** InvalidInput if the parts are not a valid partition. Length if the array length is wrong.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(next_integer_partition);
my @parts = ( 2, 1, 1, 0 );
my $len   = next_integer_partition( \@parts, 3 );
print "$len: @parts\n";
```

It prints:

```text
4: 1 1 1 1
```

**Method:** The function uses the reverse lexicographic successor rule.

### `rank`

**In plain words:** Find the place of a permutation in the sorted list of permutations.

**Call:** `rank( $permutation )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `permutation` | array ref | label | A permutation of 0 to n-1 | Each label once |

**Result:** A 128-bit hash ref `{ lo, hi }`.

**Errors:** InvalidInput if it is not a permutation. Overflow if n is too large.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(rank);
print rank( [ 1, 0, 2 ] )->{lo}, "\n";
```

It prints:

```text
2
```

**Method:** The function uses the factorial number system.

### `unrank`

**In plain words:** Find the permutation at a given place.

**Call:** `unrank( $rank, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `rank` | integer or hash ref | rank | A plain number, or `{ lo => ..., hi => ... }` for 128 bits | Less than the number of objects |
| `out` | array ref | label | Array that the function fills; its length is n | Rank less than n! |

**Result:** The array ref `$out`, filled with the permutation.

**Errors:** InvalidInput if the rank is n! or more.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(unrank);
print join( q{ }, @{ unrank( 3, [ 0, 0, 0 ] ) } ), "\n";
```

It prints:

```text
1 2 0
```

**Method:** The function is the inverse of `rank`.

### `next_permutation`

**In plain words:** Step to the next permutation in sorted order.

**Call:** `next_permutation( $items )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `items` | array ref | label | A permutation; the function changes it | Each label once |

**Result:** 1 when it moved to the next one. 0 at the last one.

**Errors:** InvalidInput if it is not a permutation.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(next_permutation);
my @items = ( 0, 1, 2 );
my $more  = next_permutation( \@items );
print "$more: @items\n";
```

It prints:

```text
1: 0 2 1
```

**Method:** The function swaps the pivot with the next larger item and reverses the tail.

### `prufer_encode`

**In plain words:** Write a labelled tree as a short code.

**Call:** `prufer_encode( $n, $edges, $work, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | integer | count | Number of tree nodes | At least 2 |
| `edges` | array ref | label | Flat list of 2 (n - 1) node labels, two per edge | A tree |
| `work` | array ref | label | Scratch array | At least n items |
| `out` | array ref | label | Array that the function fills | n - 2 items |

**Result:** The array ref `$out`, filled with the Pruefer code.

**Errors:** InvalidInput if the edges are not a tree. Length if an array has the wrong length.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(prufer_encode);
my $code = prufer_encode( 4, [ 0, 1, 1, 2, 1, 3 ], [ 0, 0, 0, 0 ], [ 0, 0 ] );
print "@{$code}\n";
```

It prints:

```text
1 1
```

**Method:** The function removes the smallest leaf n - 2 times.

### `prufer_decode`

**In plain words:** Build the tree of a Pruefer code.

**Call:** `prufer_decode( $code, $work, $out )`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `code` | array ref | label | Pruefer code | Labels below n |
| `work` | array ref | label | Scratch array | At least n items |
| `out` | array ref | label | Array that the function fills | 2 (n - 1) items |

**Result:** The array ref `$out`, filled with a flat edge list.

**Errors:** InvalidInput if a label is out of range. Length if an array has the wrong length.

**Example:**

```perl
use Math::RiceMath::Combinatorics qw(prufer_decode);
my $edges = prufer_decode( [ 1, 1 ], [ 0, 0, 0, 0 ], [ 0, 0, 0, 0, 0, 0 ] );
print "@{$edges}\n";
```

It prints:

```text
0 1 2 1 1 3
```

**Method:** The function joins the smallest leaf to the next code label.

## Errors

A function that gets a bad input throws an object. It is a subclass of `Math::RiceMath::Combinatorics::Error`. Catch it with `eval` and test it with `->isa`.

| Class | Cause | Fix |
| --- | --- | --- |
| `...::Error::InvalidInput` | A value is not allowed | Read the limits of the input |
| `...::Error::Length` | An array has the wrong length | Give the right length |
| `...::Error::Overflow` | The result does not fit | Use smaller inputs |
| `...::Error::NullPointer` | The C library got a null pointer | Report a fault |
| `...::Error::Internal` | A fault in the library | Report a fault |
| `...::Error::LibraryNotFound` | The C library is missing | Build it, or set `RICEMATH_COMBINATORICS_LIB` |

An error has the methods `status`, `kind`, `kind_name`, `field` and `reason`.

## Number types

An integer input is a Perl integer. A count or an index is a Perl integer. A 128-bit result is a hash ref with the keys `lo` and `hi`. The value is `hi * 2^64 + lo`. A rank input is a plain number or such a hash ref.

## Accuracy

All results are exact integers. The module does no floating-point work. The C library gives the same bits as the Rust library for every test row.

## Release notes

Version 0.1.0. The module is not on CPAN.

## Help

Read [the function guide](pages/functions.md) and [the C API guide](c-api.md). Report a fault in the repository.

## Technical notes

The module binds the C library with `FFI::Platypus`. Each call checks the C status code and throws an error object for a non-zero status.

The gate runs `perl -c`, `podchecker`, `perlcritic` at severity 3, `perltidy` and `prove` over `perl/t/`. A lint exception is written as `## no critic (Policy::Name) -- reason`.

The script `perl/examples/example.pl` is the example below. The test `perl/t/20-docs.t` keeps the script and its output equal to this document.

### Example

```perl
package main;

use strict;
use warnings;
use Math::RiceMath::Combinatorics qw(inverse gray_encode necklace_count rank next_permutation);

my $inv = inverse( [ 2, 0, 3, 1 ], [ 0, 0, 0, 0 ] );
print 'inverse: ',        join( q{ }, @{$inv} ), "\n";
print 'gray_encode(5): ', gray_encode(5),        "\n";
my $count = necklace_count( 4, 2 );
print 'necklace_count(4, 2): ', $count->{lo}, "\n";
my $position = rank( [ 1, 0, 2 ] );
print 'rank([1, 0, 2]): ', $position->{lo}, "\n";
my @items = ( 0, 1, 2 );
next_permutation( \@items );
print 'next_permutation: ', join( q{ }, @items ), "\n";

my $ok  = eval { inverse( [ 0, 0 ], [ 0, 0 ] ); 1 };
my $err = $@;
if ( !$ok && ref $err && $err->isa('Math::RiceMath::Combinatorics::Error') ) {
    print 'error: ', $err->kind_name, "\n";
}

1;
```

<!-- expected output of perl/examples/example.pl -->

```text
inverse: 1 3 0 2
gray_encode(5): 7
necklace_count(4, 2): 6
rank([1, 0, 2]): 2
next_permutation: 0 2 1
error: INVALID_INPUT
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
