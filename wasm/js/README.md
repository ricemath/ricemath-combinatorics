# @ricemath/combinatorics

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

Rank, unrank and next for permutations, subsets and set partitions. Also Gray codes, integer
partitions, necklaces, bracelets and Pruefer codes. The code is Rust, built to WebAssembly. It has no
dependency and works in web pages and in Node.

## Install

Install the npm package with `npm install @ricemath/combinatorics`.

If the registry does not have this version, build it from the source. Build `combinatorics.wasm` and put it next to `index.js`:

```sh
cargo build --release --target wasm32-unknown-unknown -p ricemath-combinatorics-wasm
cp target/wasm32-unknown-unknown/release/ricemath_combinatorics_wasm.wasm wasm/js/combinatorics.wasm
```

Then import the module and load the WebAssembly file once.

## Example

```js
import { readFileSync } from 'node:fs';
import { initSync, permutationRank, nextCombination, necklaceCount } from '@ricemath/combinatorics';

initSync(readFileSync(new URL(import.meta.resolve('@ricemath/combinatorics/combinatorics.wasm'))));
console.log(permutationRank([1, 0, 2]));
console.log(nextCombination(4, [0, 1]));
console.log(necklaceCount(6, 2));
```

Output:

```text
2n
[ 0, 2 ]
14n
```

In a web page, call `await init()`. It fetches `combinatorics.wasm` next to `index.js`.
You can also give `init` a `Response`, a URL or the bytes.

## Values

- A list is an array of numbers or a typed array. Each item is a non-negative safe integer.
- A result that can be above 2^53 is a `bigint`. A rank can be a `number` or a `bigint`.
- A `next` function returns the next object, or `null` after the last one. It does not change its input.
- Each call gives its memory back, also after an error.

## Errors

A function that rejects its input throws a `CombinatoricsError`. It has three fields:

- `kind`: `invalid_input`, `length`, `overflow` or `internal`.
- `argument`: the name of the argument that Rust rejects, for example `permutation`.
- `reason`: the rule in plain words.

```js
try {
  permutationRank([0, 0, 1]);
} catch (e) {
  console.log(e.kind, e.argument, e.reason);
}
```

## Functions

| Function | Result |
| --- | --- |
| `permutationRank(p)` | rank of a permutation of `0..p.length`, `bigint` |
| `permutationUnrank(rank, n)` | the permutation of `0..n` with this rank |
| `nextPermutation(items)` | next permutation in lexicographic order, or `null` |
| `inverse(p)` | inverse permutation |
| `compose(p, q)` | the list `p[q[i]]` |
| `inversions(p)` | number of inversions, `bigint` |
| `isEven(p)` | `true` for an even permutation |
| `cycleType(p)` | cycle lengths, largest first |
| `order(p)` | order of the permutation, `bigint` |
| `combinationRank(n, items)` | rank of a k-subset of `0..n`, `bigint` |
| `combinationUnrank(n, rank, k)` | the k-subset with this rank |
| `nextCombination(n, items)` | next k-subset, or `null` |
| `grayEncode(value)`, `grayDecode(code)` | binary Gray code, `bigint` |
| `setPartitionRank(growth)` | rank of a restricted growth string, `bigint` |
| `setPartitionUnrank(rank, n)` | the string of length `n` with this rank |
| `nextSetPartition(growth)` | next restricted growth string, or `null` |
| `nextIntegerPartition(parts)` | next integer partition, or `null` |
| `leastRotation(items)` | start of the least rotation |
| `nextNecklace(k, items)` | next necklace over `k` symbols, or `null` |
| `necklaceCount(n, k)`, `braceletCount(n, k)` | counts, `bigint` |
| `pruferEncode(n, edges)` | Pruefer code; `edges` is a flat list `u0, v0, u1, v1, ...` |
| `pruferDecode(code)` | flat list of edges |

## Licence

## Release notes

This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
