import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import * as wrapper from '../../wasm/js/index.js';
import { engine, setEngine } from '../src/engine.ts';
import { compose, inverse, inversions, isEven } from '../src/functions.ts';

const wasmPath = process.env.RICEMATH_COMBINATORICS_WASM;

await test('engine() before setEngine throws', (): void => {
  assert.throws(() => engine(), /setEngine/);
});

await test('the wasm module path is set', (): void => {
  assert.ok(wasmPath !== undefined && wasmPath !== '', 'RICEMATH_COMBINATORICS_WASM is not set');
});

const P = [[2, 0, 3, 1, 4]];
const Q = [[1], [2], [0], [4], [3]];
const flat = (range: number[][]): number[] => range.flat();

await test('each function equals the wrapper member', async (): Promise<void> => {
  assert.ok(wasmPath !== undefined && wasmPath !== '', 'RICEMATH_COMBINATORICS_WASM is not set');
  wrapper.initSync(readFileSync(wasmPath));
  setEngine({ f64: wrapper });
  assert.deepEqual(inverse(P).flat(), wrapper.inverse(flat(P)));
  assert.deepEqual(compose(P, Q).flat(), wrapper.compose(flat(P), flat(Q)));
  assert.equal(inversions(P), Number(wrapper.inversions(flat(P))));
  assert.equal(isEven(P), wrapper.isEven(flat(P)));
  await Promise.resolve();
});

await test('invalid input throws #NUM! naming the input', async (): Promise<void> => {
  assert.throws(() => inverse([[0, 0, 1]]), /^Error: #NUM! p: /);
  assert.throws(() => compose(P, [[0, 1]]), /#(NUM|VALUE)! /);
  assert.throws(() => isEven([[0.5]]), /#NUM! p: /);
  assert.throws(() => inversions([[-1]]), /#NUM! p: /);
  await Promise.resolve();
});
