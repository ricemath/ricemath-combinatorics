# ricemath-combinatorics for PHP

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

This library numbers, lists and counts small collections of objects, such as
orderings, subsets, ways to split a set, rings of beads and trees. It uses exact
whole numbers. PHP calls the C library through the FFI extension. It needs PHP 8.2
or later and `ext-ffi`. It has no other dependency.

## Install

The package is not on Packagist. Build it from the source. You need the full
source checkout, Rust and Cargo. These steps need no network.

1. Copy the `php/` folder to your project.
2. Build the C library: `cargo build --release --offline --locked -p ricemath-combinatorics-capi`.
3. Add the folder as a Composer path repository in your `composer.json`, then require the package by its name:

```json
{
    "repositories": [{"type": "path", "url": "php"}],
    "require": {"ricemath/combinatorics": "*@dev"}
}
```

Set `RICEMATH_COMBINATORICS_LIB` to the full path of the library file. The loader
uses this variable first. If it is not set, the loader looks in `php/lib/`, then
in the system search path. If the library does not load, the exception names each
place that it tried.

The library file is `libricemath_combinatorics_capi.so` on Linux,
`libricemath_combinatorics_capi.dylib` on macOS and
`ricemath_combinatorics_capi.dll` on Windows. Build it for the same platform as PHP.

### FFI settings for a web server

PHP allows FFI in the command line by default. For a web server, the default
`ffi.enable=preload` does not allow `FFI::cdef`. You have two choices:

- Set `ffi.enable=1` in `php.ini` for the pool that uses this package.
- Keep `ffi.enable=preload`, and load the library in a preload script (`opcache.preload`) with `FFI::load`. This package does not do that for you.

## Complete example

Save this as `example.php`. Run it with
`RICEMATH_COMBINATORICS_LIB=$PWD/target/release/libricemath_combinatorics_capi.so php -d ffi.enable=1 example.php`.

```php
<?php

declare(strict_types=1);

require __DIR__ . '/vendor/autoload.php';

use RiceMath\Combinatorics\Combinatorics;
use RiceMath\Combinatorics\CombinatoricsException;

echo 'rank = ', Combinatorics::permutationRank([2, 0, 1]), "\n";
echo 'inverse = ', implode(',', Combinatorics::inverse([2, 0, 1])), "\n";
try {
    Combinatorics::permutationRank([0, 0]);
} catch (CombinatoricsException $error) {
    echo $error->kind->name, ': ', $error->argument, "\n";
}
```

Output:

```text
rank = 4
inverse = 1,2,0
INVALID_INPUT: permutation
```

## Inputs and results

All labels, lengths, counts and ranks are dimensionless whole numbers. Positions
and ranks start at zero. Lists are PHP arrays of `int`. Each call copies its
inputs and returns a new array. Your input array is not changed. The code runs
with `error_reporting(E_ALL)` and writes no message.

Labels and sizes must not be negative. Permutations have at most 34 labels. Set
partitions have at most 25 labels.

Ranks and counts use the class `U128`. It is a readonly class with the two
unsigned 64-bit words `lo` and `hi`. Its value is `hi * 2^64 + lo`. PHP `int` is
signed, so a word at least 2^63 reads as a negative number. Use `toString()` or
`echo` to read the decimal value. Use `U128::from('123')` to make a rank from
decimal text or from a non-negative `int`.

Gray codes and the items of `nextPermutation` and `leastRotation` are 64-bit
patterns in `int`. A negative `int` stands for a value of at least 2^63.

## Errors

A rejected call throws `CombinatoricsException`. It has three read-only fields:
`kind` is a case of the enum `ErrorKind` (`INVALID_INPUT`, `LENGTH`, `OVERFLOW`,
`NULL_POINTER`, `INTERNAL` or `LIBRARY`), `argument` is the name that the C
library gives, and `reason` is the rule that was broken. `getMessage()` has all
three. The example above shows how to read the kind and the name. `LIBRARY` means
that the C library did not load. The library has no standard deviation and no
uncertain results, so no result has a note.

## Functions

A permutation contains each label from zero through n - 1 once. A subset has
strictly rising labels below n. A restricted growth string starts at zero. Each
later label is at most one plus the largest earlier label. See the
[function guide](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/functions.md)
for drawings and examples. All inputs and results have no physical unit. The
library has no `float` form, no `bulk` call and no `batch` call.

| Method and inputs | Result |
|---|---|
| `permutationRank($p)` | Lexicographic permutation rank as `U128` |
| `permutationUnrank($rank, $n)` | Permutation of n labels at that rank |
| `inverse($p)` | Inverse permutation: result[p[i]] = i |
| `compose($p, $q)` | Permutation with entries p[q[i]]; lengths must match |
| `inversions($p)` | Number of pairs i before j with p[i] greater than p[j], as `int` |
| `isEven($p)` | Whether the permutation has an even inversion count, as `bool` |
| `cycleType($p)` | Cycle lengths, largest first |
| `order($p)` | Least positive power that gives the identity, as `U128` |
| `combinationRank($n, $items)` | Rank of an increasing subset of 0 through n - 1, as `U128` |
| `combinationUnrank($n, $rank, $k)` | Subset with k items at that rank |
| `nextCombination($n, $items)` | Next increasing subset, or `null` at the end |
| `grayEncode($value)` | Binary Gray code of a 64-bit pattern |
| `grayDecode($code)` | Original 64-bit pattern |
| `setPartitionRank($growth)` | Rank of a restricted growth string, as `U128` |
| `setPartitionUnrank($rank, $n)` | Growth string with n labels at that rank |
| `nextSetPartition($growth)` | Next restricted growth string, or `null` at the end |
| `nextIntegerPartition($parts)` | Next descending positive integer partition, or `null` at the end |
| `leastRotation($items)` | Start of the least rotation; zero for an empty list |
| `nextPermutation($items)` | Next lexicographic permutation, or `null` at the end |
| `nextNecklace($k, $items)` | Next necklace over alphabet size k, or `null` at the end |
| `necklaceCount($n, $k)` | Number of necklaces of length n over k symbols, as `U128` |
| `braceletCount($n, $k)` | Number of bracelets of length n over k symbols, as `U128` |
| `pruferEncode($n, $edges)` | Pruefer code; edges are a flat list of n - 1 vertex pairs, with n at least 2 |
| `pruferDecode($code)` | Flat list of tree edges on count(code) + 2 vertices |

Rank inputs must be valid for the object size. Tree labels must be below the
vertex count. Necklace words must be least rotations, with labels below k.
`nextIntegerPartition` takes the full array as active parts. Its entries must be
positive and descending. An empty partition has no successor.

### Functions that cannot be called

None. All functions in the C header have a PHP method. The file
`php/not-in-this-package.tsv` lists any function that has no method, with its
reason. It has no line now.

## Release notes

The first PHP package calls every C function through FFI. It has exact replay tests of the library fixtures, structured errors and a loader. It needs PHP 8.2 or later.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
