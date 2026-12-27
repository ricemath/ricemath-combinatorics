# pyrmathcombinatorics

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

Exact combinatorial functions for Python 3.10 or later. The package calls the
C library with `ctypes`. Each wheel includes that library. It has no Python
runtime or build dependencies.

## Install

```sh
pip install pyrmathcombinatorics
```

The release on PyPI can have fewer functions than this page.

### Build from the source

Build from a full repository checkout. Rust and Cargo must be installed.
The build uses the local workspace and needs no network. Run each command
from the repository root, in this order.

```sh
cargo build --offline --locked --release -p ricemath-combinatorics-capi
cp LICENSE-MIT LICENSE-APACHE NOTICE python/
python3 python/build_backend.py target/python-dist
python3 -m pip install --no-index target/python-dist/*.whl
```

The `cp` command copies the licence files into `python/`. The build needs them there.
A PEP 517 frontend can also build `python/` with build isolation disabled.
Run the `cp` command first. Build a wheel on each target platform. These wheels use the platform tag of
the build interpreter. They make no manylinux compatibility claim.

## Example

```python
>>> import pyrmathcombinatorics as rc
>>> rc.rank(permutation=[2, 0, 1])
4
>>> list(rc.permutations([0, 1]))
[[0, 1], [1, 0]]
```

All labels, lengths, counts and ranks are dimensionless integers. Positions and
ranks start at zero. Results are Python integers, booleans, lists or `None`.
Inputs use sequences of integers. Buffers are private. Calls copy their inputs.
Calls from separate threads use separate buffers and error details.

Ranks and counts fit unsigned 128-bit integers. Gray codes and the items of
`next_permutation` and `least_rotation` fit unsigned 64-bit integers. Other labels
and lengths fit the platform's `size_t`. Booleans and floats are rejected as
integer inputs. The Rust limits also apply: permutations have at most 34 labels;
set partitions have at most 25 labels. Memory allocation can raise `MemoryError`.

## Errors

`CombinatoricsError` is a `ValueError`. It has `kind`, `name` and `reason` fields.
`CombinatoricsOverflowError` is also an `OverflowError`. The fields preserve the
C library error details. Python integer range checks use `invalid_input`.

```python
>>> try:
...     rc.rank([0, 0])
... except rc.CombinatoricsError as error:
...     print(error.kind, error.name)
invalid_input permutation
```

Use `str(error)` to read the argument name and reason. Kinds are `invalid_input`,
`length`, `overflow`, `null_pointer` and `internal`.

## Functions

Input argument names match Rust. Output and work buffers are omitted. For unrank
functions, `n` or `k` gives the output length. `permutation_rank` and
`permutation_unrank` are aliases for `rank` and `unrank`.

| Function | Result |
|---|---|
| `rank(permutation)` | Lexicographic permutation rank |
| `unrank(rank, n)` | Permutation of `0..n` |
| `inverse(p)` | Inverse permutation |
| `compose(p, q)` | Permutation with entries `p[q[i]]` |
| `inversions(p)` | Number of inverted pairs |
| `is_even(p)` | Whether the permutation is even |
| `cycle_type(p)` | Cycle lengths, largest first |
| `order(p)` | Least positive power that is the identity |
| `combination_rank(n, items)` | Rank of an increasing subset of `0..n` |
| `combination_unrank(n, rank, k)` | Subset with k items |
| `gray_encode(value)` | Binary Gray code |
| `gray_decode(code)` | Decoded integer |
| `set_partition_rank(growth)` | Rank of a restricted growth string |
| `set_partition_unrank(rank, n)` | Growth string with n labels |
| `least_rotation(items)` | Start of the least rotation; zero for an empty list |
| `necklace_count(n, k)` | Number of necklaces of length n over k symbols |
| `bracelet_count(n, k)` | Number of bracelets of length n over k symbols |
| `prufer_encode(n, edges)` | Pruefer code; edges are a flat list of vertex pairs |
| `prufer_decode(code)` | Flat list of tree edges |
| `next_permutation(items)` | Next lexicographic permutation |
| `next_combination(n, items)` | Next increasing subset |
| `next_set_partition(growth)` | Next restricted growth string |
| `next_integer_partition(parts)` | Next descending integer partition |
| `next_necklace(k, items)` | Next necklace over k symbols |

Each `next_` function returns a new list, or `None` at the end. For integer
partitions, the full input is active. The package supplies the spare capacity. Inputs must be positive and descending.
An empty partition is permitted and has no successor.

The iterators `permutations(items)`, `combinations(n, items)`,
`set_partitions(growth)`, `integer_partitions(parts)` and `necklaces(k, items)`
yield the supplied starting object and each successor. To walk all objects,
start with sorted permutation items, `range(k)` for subsets, all-zero growth
strings or necklaces, or `[n]` for integer partitions. Iterators validate the
start before yielding. Each yielded list is independent.

## Release notes

This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
