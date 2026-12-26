# Combinatorics in Excel

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#kotlin) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#php) | [Swift (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#swift) | [Visual Basic (under construction)](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/pages/under-construction.md#vb)

The Excel add-in gives the functions of this library as Excel custom functions. They have the
namespace `COMBINATORICS`. You type a formula in a cell, for example
`=COMBINATORICS.RANK({2;0;1})`, and Excel shows the result.

## Status

Nothing is published. The add-in is not in AppSource and no npm package exists. A native XLL add-in
follows in a later step. Today you build the add-in yourself and load it with the steps in
[Build and sideload](#build-and-sideload).

## Functions

All functions use double precision only. A whole number above 2^53 is not exact in a double. For
that reason a count above 2^53 comes back as digit text, and a big argument is given as digit text.
A range is read row by row. A list result is one column.

| Excel name | Arguments (unit, range) | Rust function |
| --- | --- | --- |
| `COMBINATORICS.RANK` | `permutation`: range of whole numbers 0 to n-1, each once | `permutation::rank` |
| `COMBINATORICS.UNRANK` | `rank`: whole number or digit text; `out`: n items | `permutation::unrank` |
| `COMBINATORICS.NEXT_PERMUTATION` | `items`: range of whole numbers | `permutation::next_permutation` |
| `COMBINATORICS.INVERSE` | `p`: range, permutation of 0 to n-1 | `arithmetic::inverse` |
| `COMBINATORICS.COMPOSE` | `p`, `q`: ranges of the same length | `arithmetic::compose` |
| `COMBINATORICS.INVERSIONS` | `p`: range, permutation of 0 to n-1 | `arithmetic::inversions` |
| `COMBINATORICS.IS_EVEN` | `p`: range, permutation of 0 to n-1 | `arithmetic::is_even` |
| `COMBINATORICS.CYCLE_TYPE` | `p`: range, permutation of 0 to n-1 | `arithmetic::cycle_type` |
| `COMBINATORICS.ORDER` | `p`: range, permutation of 0 to n-1 | `arithmetic::order` |
| `COMBINATORICS.COMBINATION_RANK` | `n`: size of the base set; `items`: increasing range below n | `combination::combination_rank` |
| `COMBINATORICS.COMBINATION_UNRANK` | `n`: size of the base set; `rank`: whole number or digit text; `out`: size k | `combination::combination_unrank` |
| `COMBINATORICS.NEXT_COMBINATION` | `n`: size of the base set; `items`: increasing range below n | `combination::next_combination` |
| `COMBINATORICS.GRAY_ENCODE` | `value`: whole number 0 to 2^64-1 (digit text above 2^53) | `gray::gray_encode` |
| `COMBINATORICS.GRAY_DECODE` | `code`: whole number 0 to 2^64-1 (digit text above 2^53) | `gray::gray_decode` |
| `COMBINATORICS.LEAST_ROTATION` | `items`: range of whole numbers | `necklace::least_rotation` |
| `COMBINATORICS.NEXT_NECKLACE` | `k`: number of symbols; `items`: range below k | `necklace::next_necklace` |
| `COMBINATORICS.NECKLACE_COUNT` | `n`: beads; `k`: colours | `necklace::necklace_count` |
| `COMBINATORICS.BRACELET_COUNT` | `n`: beads; `k`: colours | `necklace::bracelet_count` |
| `COMBINATORICS.SET_PARTITION_RANK` | `growth`: range, restricted growth string | `partition::set_partition_rank` |
| `COMBINATORICS.SET_PARTITION_UNRANK` | `rank`: whole number or digit text; `out`: n items | `partition::set_partition_unrank` |
| `COMBINATORICS.NEXT_SET_PARTITION` | `growth`: range, restricted growth string | `partition::next_set_partition` |
| `COMBINATORICS.NEXT_INTEGER_PARTITION` | `parts`: range in falling order; `len`: parts to use (empty for all) | `partition::next_integer_partition` |
| `COMBINATORICS.PRUFER_ENCODE` | `n`: nodes (2 or more); `edges`: n-1 node pairs | `tree::prufer_encode` |
| `COMBINATORICS.PRUFER_DECODE` | `code`: range of whole numbers 0 to n-1 | `tree::prufer_decode` |

The Excel id of a function is its name after `COMBINATORICS.`. The file `excel/generated/functions.json`
holds the same ids with the description of each argument.

## Errors

A wrong input gives an Excel error. The hover text of the cell holds a message that names the input.

| Excel error | Cause | Example message |
| --- | --- | --- |
| `#NUM!` | The library rejects the input (not a permutation, a number out of range, not a whole number). | `p: must hold each of 0..n one time` |
| `#VALUE!` | Another failure, for example two ranges of different length. | `q: length 2, expected 3` |
| `#N/A` | The function has no next item: the input is the last one. | `no next item: this is the last one` |

## How it works

Excel loads one shared runtime page (`excel/src/functions.html`). The page loads the WebAssembly
module of the library and sets the engine. The file `excel/generated/functions.json` is made from the
JSDoc of `excel/src/functions.ts`, and the manifest points to it. Each custom function reads its
ranges, calls the matching function of the module, and maps an error. The mathematics is the Rust
code. The add-in has no mathematics of its own.

## Build and sideload

These are owner steps. The gate does not run them.

1. Build the add-in: `node excel/tools/addin.mjs build target/excel/dist`.
2. Serve the folder `target/excel/dist` over HTTPS on `localhost:3000`.
3. In Excel choose Insert > Add-ins > Upload My Add-in, and select `excel/manifest.xml`.

The URLs in the manifest are placeholders. The online `office-addin-manifest validate` check is an
owner check.

## Lint and tests

The gate runs these steps for the add-in: the check of `functions.json`, `tsc --strict --noEmit`,
eslint (typescript-eslint strict) with `--max-warnings 0`, `prettier --check`, the manifest check,
the Node tests in `excel/tests/` over the wasm module, and the add-in build.

The host tools are in one prefix. Install them with:

```text
npm install --prefix ~/.local/share/ricemath-js-tools typescript eslint typescript-eslint prettier @types/node
```

A lint exception needs a reason on the same line:
`// eslint-disable-next-line <rule> -- <reason>`. A line without a reason fails the gate.

## Example

The program `excel/examples/example.ts` runs six formulas over the wasm module and prints the cell
text, with 12 significant digits. Two cells hold an error. The test `excel/tests/docs.test.ts` runs
the program and compares its output with the block that follows the marker.

<!-- expected output of excel/examples/example.ts -->
```text
=COMBINATORICS.RANK({2;0;1})           4
=COMBINATORICS.NECKLACE_COUNT(6,3)     130
=COMBINATORICS.GRAY_ENCODE(10)         15
=COMBINATORICS.ORDER({1;2;0;4;3})      6
=COMBINATORICS.INVERSE({0;0;1})        #NUM! p: must hold each of 0..n one time
=COMBINATORICS.COMPOSE({0;1;2},{1;0})  #VALUE! q: length 2, expected 3
```

The source:

```ts
import { readFileSync } from 'node:fs';
import * as wrapper from '../../wasm/js/index.js';
import { setEngine } from '../src/engine.ts';
import * as fn from '../src/functions.ts';

/** One formula as typed in a cell, and the function that gives its cell value. */
interface Row {
  readonly formula: string;
  readonly run: () => unknown;
}

const ROWS: readonly Row[] = [
  { formula: '=COMBINATORICS.RANK({2;0;1})', run: () => fn.rank([[2], [0], [1]]) },
  { formula: '=COMBINATORICS.NECKLACE_COUNT(6,3)', run: () => fn.necklaceCount(6, 3) },
  { formula: '=COMBINATORICS.GRAY_ENCODE(10)', run: () => fn.grayEncode(10) },
  { formula: '=COMBINATORICS.ORDER({1;2;0;4;3})', run: () => fn.order([[1], [2], [0], [4], [3]]) },
  { formula: '=COMBINATORICS.INVERSE({0;0;1})', run: () => fn.inverse([[0], [0], [1]]) },
  {
    formula: '=COMBINATORICS.COMPOSE({0;1;2},{1;0})',
    run: () => fn.compose([[0], [1], [2]], [[1], [0]]),
  },
];

/** Shows a cell value with 12 significant digits. */
function show(value: unknown): string {
  if (typeof value === 'number') {
    return String(Number(value.toPrecision(12)));
  }
  return String(value);
}

/** Shows what Excel shows for one formula: the value, or the error code with its message. */
function cell(row: Row): string {
  try {
    return show(row.run());
  } catch (error) {
    return error instanceof Error ? error.message : String(error);
  }
}

/** Loads the module named by the first argument and prints the table. */
function main(wasmPath: string | undefined): void {
  if (wasmPath === undefined || wasmPath === '') {
    throw new Error('usage: example.ts <path of combinatorics.wasm>');
  }
  wrapper.initSync(readFileSync(wasmPath));
  setEngine({ f64: wrapper });
  const width = Math.max(...ROWS.map((row) => row.formula.length));
  for (const row of ROWS) {
    console.log(`${row.formula.padEnd(width)}  ${cell(row)}`);
  }
}

main(process.argv[2]);
```

## Release notes

This version has all 24 functions of the library. See the [change log](https://github.com/ricemath/ricemath-combinatorics/blob/main/CHANGELOG.md) for each change.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
