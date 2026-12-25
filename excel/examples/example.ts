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
