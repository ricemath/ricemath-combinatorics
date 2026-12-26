# Excel XLL add-in

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

The XLL add-in gives Excel for Windows the functions of this library. It numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. See [the function guide](pages/functions.md) for plain words on each function.

The add-in is for 64-bit Excel for Windows only. It is not signed and it is not published. Excel calls the C library of `capi/` directly. It needs no web server.

You can also use the Office.js add-in of [docs/excel.md](excel.md) where it exists (web, Mac and Windows). The XLL runs on the Windows desktop only and is faster on large sheets. Both use the same names `COMBINATORICS.<ID>`. Load only one of them.

## Install

These steps are for the owner of the computer. Do them yourself.

1. Build the XLL (see [Build](#build)). The output is `target/xll/ricemath_combinatorics.xll`.
2. Copy the XLL to a trusted folder.
3. The add-in is never signed (owner decision D55). Right-click the file, choose Properties, tick Unblock, then choose OK. Do this before you add the file.
4. In Excel choose File > Options > Add-ins. At Manage choose Excel Add-ins, then Go, then Browse. Choose the XLL file.
5. Windows SmartScreen or Excel can show a warning about an unsigned add-in. The warning is expected. Choose to run the file only when you built it yourself.

The build has no signing step and no certificate placeholder.

## Quick start

Type these formulas in a cell. The results below come from the checked example of the harness.

<!-- expected output of the XLL harness example -->

```text
=COMBINATORICS.INVERSE({2,0,1,3}) -> {1,2,0,3}
=COMBINATORICS.GRAY_ENCODE(6) -> 5
=COMBINATORICS.NECKLACE_COUNT(4,2) -> 6
=COMBINATORICS.NEXT_COMBINATION(5,{2,3,4}) -> #NUM!
```

The first three lines show a result. The last line shows an error: after the last subset there is no next subset, so the result is `#NUM!`. The harness prints numbers with 12 significant digits.

## Functions

| Excel name | Arguments | C function |
| --- | --- | --- |
| `COMBINATORICS.INVERSE` | `p` | `rm_combinatorics_inverse` |
| `COMBINATORICS.COMPOSE` | `p`, `q` | `rm_combinatorics_compose` |
| `COMBINATORICS.INVERSIONS` | `p` | `rm_combinatorics_inversions` |
| `COMBINATORICS.IS_EVEN` | `p` | `rm_combinatorics_is_even` |
| `COMBINATORICS.CYCLE_TYPE` | `p`, `out` | `rm_combinatorics_cycle_type` |
| `COMBINATORICS.ORDER` | `p` | `rm_combinatorics_order` |
| `COMBINATORICS.COMBINATION_RANK` | `n`, `items` | `rm_combinatorics_combination_rank` |
| `COMBINATORICS.COMBINATION_UNRANK` | `n`, `rank`, `out` | `rm_combinatorics_combination_unrank` |
| `COMBINATORICS.NEXT_COMBINATION` | `n`, `items` | `rm_combinatorics_next_combination` |
| `COMBINATORICS.GRAY_ENCODE` | `value` | `rm_combinatorics_gray_encode` |
| `COMBINATORICS.GRAY_DECODE` | `code` | `rm_combinatorics_gray_decode` |
| `COMBINATORICS.LEAST_ROTATION` | `items` | `rm_combinatorics_least_rotation` |
| `COMBINATORICS.NEXT_NECKLACE` | `k`, `items` | `rm_combinatorics_next_necklace` |
| `COMBINATORICS.NECKLACE_COUNT` | `n`, `k` | `rm_combinatorics_necklace_count` |
| `COMBINATORICS.BRACELET_COUNT` | `n`, `k` | `rm_combinatorics_bracelet_count` |
| `COMBINATORICS.SET_PARTITION_RANK` | `growth` | `rm_combinatorics_set_partition_rank` |
| `COMBINATORICS.SET_PARTITION_UNRANK` | `rank`, `out` | `rm_combinatorics_set_partition_unrank` |
| `COMBINATORICS.NEXT_SET_PARTITION` | `growth` | `rm_combinatorics_next_set_partition` |
| `COMBINATORICS.NEXT_INTEGER_PARTITION` | `parts`, `len` | `rm_combinatorics_next_integer_partition` |
| `COMBINATORICS.NEXT_PERMUTATION` | `items` | `rm_combinatorics_next_permutation` |
| `COMBINATORICS.PERMUTATION_RANK` | `p` | `rm_combinatorics_permutation_rank` |
| `COMBINATORICS.PERMUTATION_UNRANK` | `rank`, `out` | `rm_combinatorics_permutation_unrank` |
| `COMBINATORICS.PRUFER_ENCODE` | `n`, `edges`, `work`, `out` | `rm_combinatorics_prufer_encode` |
| `COMBINATORICS.PRUFER_DECODE` | `code`, `work`, `out` | `rm_combinatorics_prufer_decode` |

### `COMBINATORICS.INVERSE`

**In plain words:** Inverse of a permutation. Result: a row of 0-based positions.

**Call:** `=COMBINATORICS.INVERSE(p)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Inverse of a permutation. Result: a row of 0-based positions.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.INVERSE({2,0,1,3})` gives `{1,2,0,3}`.

**Method:** the XLL reads the cells, calls `rm_combinatorics_inverse` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.COMPOSE`

**In plain words:** Product of two permutations: result[i] = p[q[i]]. Result: a row of 0-based positions.

**Call:** `=COMBINATORICS.COMPOSE(p, q)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | First permutation of 0..n-1 | whole numbers below 2^53 |
| `q` | range | positions | Second permutation of the same length | whole numbers below 2^53 |

**Result:** Product of two permutations: result[i] = p[q[i]]. Result: a row of 0-based positions.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.COMPOSE(p, q)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_compose` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.INVERSIONS`

**In plain words:** Number of inversions of a permutation (a count of pairs).

**Call:** `=COMBINATORICS.INVERSIONS(p)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Number of inversions of a permutation (a count of pairs).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.INVERSIONS(p)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_inversions` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.IS_EVEN`

**In plain words:** 1 if a permutation is even, 0 if it is odd.

**Call:** `=COMBINATORICS.IS_EVEN(p)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** 1 if a permutation is even, 0 if it is odd.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.IS_EVEN(p)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_is_even` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.CYCLE_TYPE`

**In plain words:** Cycle lengths of a permutation, largest first. Result: a row of counts.

**Call:** `=COMBINATORICS.CYCLE_TYPE(p, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |
| `out` | number | a count of cells | Size of the output buffer | whole numbers below 2^53 |

**Result:** Cycle lengths of a permutation, largest first. Result: a row of counts.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.CYCLE_TYPE(p, out)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_cycle_type` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.ORDER`

**In plain words:** Order of a permutation (a count). #NUM! when it is 2^53 or more.

**Call:** `=COMBINATORICS.ORDER(p)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Order of a permutation (a count). #NUM! when it is 2^53 or more.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.ORDER(p)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_order` of the arithmetic module and writes the result back. Module: `arithmetic`.

### `COMBINATORICS.COMBINATION_RANK`

**In plain words:** Rank of a k-subset of 0..n-1 (a count).

**Call:** `=COMBINATORICS.COMBINATION_RANK(n, items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Size of the ground set | whole numbers below 2^53 |
| `items` | range | items | The subset as a row of increasing whole numbers | whole numbers below 2^53 |

**Result:** Rank of a k-subset of 0..n-1 (a count).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.COMBINATION_RANK(n, items)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_combination_rank` of the combination module and writes the result back. Module: `combination`.

### `COMBINATORICS.COMBINATION_UNRANK`

**In plain words:** The k-subset of 0..n-1 with a given rank. Result: a row of items.

**Call:** `=COMBINATORICS.COMBINATION_UNRANK(n, rank, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Size of the ground set | whole numbers below 2^53 |
| `rank` | number | a count | Rank of the subset | whole numbers below 2^53 |
| `out` | number | a count | Size k of the subset | whole numbers below 2^53 |

**Result:** The k-subset of 0..n-1 with a given rank. Result: a row of items.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.COMBINATION_UNRANK(n, rank, out)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_combination_unrank` of the combination module and writes the result back. Module: `combination`.

### `COMBINATORICS.NEXT_COMBINATION`

**In plain words:** Next k-subset in lexicographic order. #NUM! after the last one.

**Call:** `=COMBINATORICS.NEXT_COMBINATION(n, items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Size of the ground set | whole numbers below 2^53 |
| `items` | range | items | The subset as a row of increasing whole numbers | whole numbers below 2^53 |

**Result:** Next k-subset in lexicographic order. #NUM! after the last one.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NEXT_COMBINATION(5,{2,3,4})` gives `#NUM!`.

**Method:** the XLL reads the cells, calls `rm_combinatorics_next_combination` of the combination module and writes the result back. Module: `combination`.

### `COMBINATORICS.GRAY_ENCODE`

**In plain words:** Binary Gray code of a whole number.

**Call:** `=COMBINATORICS.GRAY_ENCODE(value)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `value` | number | a value | Whole number below 2^53 | whole numbers below 2^53 |

**Result:** Binary Gray code of a whole number.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.GRAY_ENCODE(6)` gives `5`.

**Method:** the XLL reads the cells, calls `rm_combinatorics_gray_encode` of the gray module and writes the result back. Module: `gray`.

### `COMBINATORICS.GRAY_DECODE`

**In plain words:** Whole number of a binary Gray code.

**Call:** `=COMBINATORICS.GRAY_DECODE(code)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `code` | number | a code | Gray code, a whole number below 2^53 | whole numbers below 2^53 |

**Result:** Whole number of a binary Gray code.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.GRAY_DECODE(code)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_gray_decode` of the gray module and writes the result back. Module: `gray`.

### `COMBINATORICS.LEAST_ROTATION`

**In plain words:** Start of the least rotation of a row (a 0-based position).

**Call:** `=COMBINATORICS.LEAST_ROTATION(items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `items` | range | items | Row of whole numbers | whole numbers below 2^53 |

**Result:** Start of the least rotation of a row (a 0-based position).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.LEAST_ROTATION(items)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_least_rotation` of the necklace module and writes the result back. Module: `necklace`.

### `COMBINATORICS.NEXT_NECKLACE`

**In plain words:** Next necklace over k symbols. #NUM! after the last one.

**Call:** `=COMBINATORICS.NEXT_NECKLACE(k, items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `k` | number | a count | Number of symbols | whole numbers below 2^53 |
| `items` | range | symbols | The necklace as a row of whole numbers below k | whole numbers below 2^53 |

**Result:** Next necklace over k symbols. #NUM! after the last one.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NEXT_NECKLACE(k, items)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_next_necklace` of the necklace module and writes the result back. Module: `necklace`.

### `COMBINATORICS.NECKLACE_COUNT`

**In plain words:** Number of necklaces of length n over k symbols (a count).

**Call:** `=COMBINATORICS.NECKLACE_COUNT(n, k)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Length | whole numbers below 2^53 |
| `k` | number | a count | Number of symbols | whole numbers below 2^53 |

**Result:** Number of necklaces of length n over k symbols (a count).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NECKLACE_COUNT(4,2)` gives `6`.

**Method:** the XLL reads the cells, calls `rm_combinatorics_necklace_count` of the necklace module and writes the result back. Module: `necklace`.

### `COMBINATORICS.BRACELET_COUNT`

**In plain words:** Number of bracelets of length n over k symbols (a count).

**Call:** `=COMBINATORICS.BRACELET_COUNT(n, k)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Length | whole numbers below 2^53 |
| `k` | number | a count | Number of symbols | whole numbers below 2^53 |

**Result:** Number of bracelets of length n over k symbols (a count).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.BRACELET_COUNT(n, k)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_bracelet_count` of the necklace module and writes the result back. Module: `necklace`.

### `COMBINATORICS.SET_PARTITION_RANK`

**In plain words:** Rank of a set partition (a count).

**Call:** `=COMBINATORICS.SET_PARTITION_RANK(growth)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `growth` | range | block numbers | Restricted growth string as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Rank of a set partition (a count).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.SET_PARTITION_RANK(growth)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_set_partition_rank` of the partition module and writes the result back. Module: `partition`.

### `COMBINATORICS.SET_PARTITION_UNRANK`

**In plain words:** Set partition with a given rank. Result: a row of block numbers.

**Call:** `=COMBINATORICS.SET_PARTITION_UNRANK(rank, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `rank` | number | a count | Rank of the set partition | whole numbers below 2^53 |
| `out` | number | a count | Number of items | whole numbers below 2^53 |

**Result:** Set partition with a given rank. Result: a row of block numbers.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.SET_PARTITION_UNRANK(rank, out)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_set_partition_unrank` of the partition module and writes the result back. Module: `partition`.

### `COMBINATORICS.NEXT_SET_PARTITION`

**In plain words:** Next restricted growth string. #NUM! after the last one.

**Call:** `=COMBINATORICS.NEXT_SET_PARTITION(growth)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `growth` | range | block numbers | Restricted growth string as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Next restricted growth string. #NUM! after the last one.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NEXT_SET_PARTITION(growth)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_next_set_partition` of the partition module and writes the result back. Module: `partition`.

### `COMBINATORICS.NEXT_INTEGER_PARTITION`

**In plain words:** Next integer partition. Result: a row of parts.

**Call:** `=COMBINATORICS.NEXT_INTEGER_PARTITION(parts, len)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `parts` | range |  | Parts as a row of whole numbers, largest first. | whole numbers below 2^53 |
| `len` | number | a count | Number of parts in use | whole numbers below 2^53 |

**Result:** Next integer partition. Result: a row of parts.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NEXT_INTEGER_PARTITION(parts, len)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_next_integer_partition` of the partition module and writes the result back. Module: `partition`.

### `COMBINATORICS.NEXT_PERMUTATION`

**In plain words:** Next permutation in lexicographic order. #NUM! after the last one.

**Call:** `=COMBINATORICS.NEXT_PERMUTATION(items)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `items` | range | items | Row of whole numbers | whole numbers below 2^53 |

**Result:** Next permutation in lexicographic order. #NUM! after the last one.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.NEXT_PERMUTATION(items)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_next_permutation` of the permutation module and writes the result back. Module: `permutation`.

### `COMBINATORICS.PERMUTATION_RANK`

**In plain words:** Rank of a permutation of 0..n-1 (a count). #NUM! when it is not a permutation or the rank is 2^53 or more.

**Call:** `=COMBINATORICS.PERMUTATION_RANK(p)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `p` | range | positions | Permutation of 0..n-1 as a row or column of whole numbers | whole numbers below 2^53 |

**Result:** Rank of the permutation (a count).

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status: a number repeats or is outside 0..n-1, or the rank is 2^53 or more. | Give a permutation of 0..n-1. |
| `#VALUE!` | A cell holds text. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.PERMUTATION_RANK(p)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_permutation_rank` of the permutation module and writes the result back. Module: `permutation`.

### `COMBINATORICS.PERMUTATION_UNRANK`

**In plain words:** Permutation of 0..out-1 with a given rank. Result: a row of positions. #NUM! when the rank is too big.

**Call:** `=COMBINATORICS.PERMUTATION_UNRANK(rank, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `rank` | number | count | Rank of the permutation | whole number below 2^53 |
| `out` | number | count | Number of items | whole number, at least 1 |

**Result:** A row of positions, one per item.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status: the rank is negative or not less than out factorial. | Give a rank in range. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.PERMUTATION_UNRANK(rank, out)`. Use the argument rules above.

**Method:** the XLL reads the arguments, calls `rm_combinatorics_permutation_unrank` of the permutation module and writes the result back. Module: `permutation`.

### `COMBINATORICS.PRUFER_ENCODE`

**In plain words:** Pruefer code of a tree. Result: a row of vertex numbers.

**Call:** `=COMBINATORICS.PRUFER_ENCODE(n, edges, work, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `n` | number | a count | Number of vertices | whole numbers below 2^53 |
| `edges` | range |  | Edges as a row: 2 (n - 1) vertex numbers. | whole numbers below 2^53 |
| `work` | number | a count | Size of the work buffer, at least n | whole numbers below 2^53 |
| `out` | number | a count | Size of the output, at least n - 2 | whole numbers below 2^53 |

**Result:** Pruefer code of a tree. Result: a row of vertex numbers.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.PRUFER_ENCODE(n, edges, work, out)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_prufer_encode` of the tree module and writes the result back. Module: `tree`.

### `COMBINATORICS.PRUFER_DECODE`

**In plain words:** Edges of the tree of a Pruefer code. Result: a row of vertex numbers.

**Call:** `=COMBINATORICS.PRUFER_DECODE(code, work, out)`

**Inputs:**

| Name | Type | Unit | Meaning | Limits |
| --- | --- | --- | --- | --- |
| `code` | range |  | Pruefer code as a row of vertex numbers. | whole numbers below 2^53 |
| `work` | number | a count | Size of the work buffer, at least length + 2 | whole numbers below 2^53 |
| `out` | number | a count | Size of the output, at least 2 (length + 1) | whole numbers below 2^53 |

**Result:** Edges of the tree of a Pruefer code. Result: a row of vertex numbers.

**Errors:**

| Error | Cause | Fix |
| --- | --- | --- |
| `#NUM!` | The C library gives an error status, or a number is not a whole number, is negative, or is 2^53 or more. | Give valid whole numbers. |
| `#VALUE!` | A cell holds text, or the output size is zero. | Use numbers in the cells. |

**Example:** `=COMBINATORICS.PRUFER_DECODE(code, work, out)`. Use the argument rules above.

**Method:** the XLL reads the cells, calls `rm_combinatorics_prufer_decode` of the tree module and writes the result back. Module: `tree`.

## Errors

- `#NUM!`: the C library found bad input, a result does not exist (for example after the last item), or a whole number is 2^53 or more.
- `#VALUE!`: a cell holds text, or a buffer size is zero.

## Number types

Excel cells hold 64-bit floating point numbers. An argument must be a whole number below 2^53, or the function gives `#NUM!`. A count of 2^53 or more also gives `#NUM!`.

## Accuracy

Results are exact whole numbers. The harness compares each result bit for bit with the C library and replays every fixture row under wine.

## Build

Run `tools/gate.sh`. It builds the static library of `capi/` for the Rust target `x86_64-pc-windows-gnu`, then builds the XLL with `x86_64-w64-mingw32-gcc`. The output is `target/xll/ricemath_combinatorics.xll`. You need mingw-w64, the Rust windows-gnu target, clang-tidy, cppcheck and wine.

## The declarations

The file `excel-xll/src/xll_abi.h` holds our own text of the Excel C API declarations. We wrote it from the public reference. No Microsoft SDK file is in the tree, and none is fetched. We chose this so that the licence of the SDK does not apply to this project. Size checks in the build pin the layout of each structure.

## Lint and tests

- The gcc flags are `-std=c11 -O2 -Wall -Wextra -Wpedantic -Werror -Wconversion -Wsign-conversion` and more (see `tools/gate.sh`).
- clang-tidy and cppcheck check `excel-xll/src/xll.c` and `excel-xll/tests/harness.c`.
- The harness `harness.exe` plays the Excel host under wine. It loads the XLL, checks each registration, calls each function and replays the fixtures. It also checks this document: the example block above and the Excel names.
- The wine prefix is `target/xll/wine`. The gate sets `WINEDLLOVERRIDES="mscoree,mshtml="`.
- A lint exception is written as `// NOLINT(<check>): <reason>` or `// cppcheck-suppress <id> ; <reason>`.

## Release notes

- The XLL has 24 functions: every C export of the header has a UDF. `COMBINATORICS.PERMUTATION_RANK` and `COMBINATORICS.PERMUTATION_UNRANK` are the last two added.

## Help

Read [the function guide](pages/functions.md) and [the C API guide](c-api.md).

## Technical notes

The XLL exports `xlAutoOpen`, which registers each function with `xlfRegister`. Each result is an `XLOPER12`.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
