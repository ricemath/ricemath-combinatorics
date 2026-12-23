import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import * as wrapper from '../../wasm/js/index.js';
import { setEngine } from '../src/engine.ts';
import * as fn from '../src/functions.ts';
import { list, range, readFixtures, whole } from './lib/fixtures.ts';
import type { FixtureRow } from './lib/fixtures.ts';

const wasmPath = process.env.RICEMATH_COMBINATORICS_WASM;
assert.ok(wasmPath !== undefined && wasmPath !== '', 'RICEMATH_COMBINATORICS_WASM is not set');
wrapper.initSync(readFileSync(wasmPath));
setEngine({ f64: wrapper });

const col = (items: number[]): number[][] => items.map((item) => [item]);
const column = (text: string): number[][] => col(list(text));
const arg = (row: FixtureRow, index: number): string => row.args[index] ?? '';

/** Wrapper member that each custom function wraps; every f64 member must be listed once. */
const MEMBERS: Record<string, string> = {
  permutationRank: 'rank',
  permutationUnrank: 'unrank',
  nextPermutation: 'nextPermutation',
  inverse: 'inverse',
  compose: 'compose',
  inversions: 'inversions',
  isEven: 'isEven',
  cycleType: 'cycleType',
  order: 'order',
  combinationRank: 'combinationRank',
  combinationUnrank: 'combinationUnrank',
  nextCombination: 'nextCombination',
  grayEncode: 'grayEncode',
  grayDecode: 'grayDecode',
  setPartitionRank: 'setPartitionRank',
  setPartitionUnrank: 'setPartitionUnrank',
  nextSetPartition: 'nextSetPartition',
  nextIntegerPartition: 'nextIntegerPartition',
  leastRotation: 'leastRotation',
  nextNecklace: 'nextNecklace',
  necklaceCount: 'necklaceCount',
  braceletCount: 'braceletCount',
  pruferEncode: 'pruferEncode',
  pruferDecode: 'pruferDecode',
};

/** Wrapper members that have no custom function. A test fails when this list changes. */
const UNBOUND: string[] = [];

const NOT_MEMBERS = new Set(['init', 'initSync', 'CombinatoricsError']);

/** Enumerates a series with a successor function until it gives #N/A. */
function series(first: number[], next: (items: number[][]) => number[][]): number[][] {
  const all = [first];
  let current = first;
  for (;;) {
    try {
      current = next([current]).flat();
    } catch (error) {
      assert.match(String(error), /#N\/A/);
      return all;
    }
    all.push(current);
  }
}

await test('every wrapper member has one custom function', (): void => {
  const found = Object.keys(wrapper).filter((name) => !NOT_MEMBERS.has(name));
  const missing = found.filter((name) => !(name in MEMBERS) && !UNBOUND.includes(name));
  assert.deepEqual(missing, [], `wrapper members without a custom function: ${missing.join(', ')}`);
  for (const [member, name] of Object.entries(MEMBERS)) {
    assert.ok(member in wrapper, `${member} is not a wrapper member`);
    assert.equal(typeof (fn as Record<string, unknown>)[name], 'function', `${name} is missing`);
  }
  assert.deepEqual(UNBOUND, []);
});

await test('every fixture row is replayed through the custom functions', (): void => {
  const rows = readFixtures();
  assert.ok(rows.length > 1000, 'the fixture file is empty or short');
  let replayed = 0;
  for (const row of rows) {
    const a0 = arg(row, 0);
    const a1 = arg(row, 1);
    assert.equal(row.error, '', `error rows are not in the fixtures: ${row.function}`);
    switch (row.function) {
      case 'permutation_rank': {
        assert.equal(fn.rank(range(a0)), whole(row.value));
        assert.deepEqual(fn.unrank(whole(row.value), list(a0).length), col(list(a0)));
        break;
      }
      case 'next_permutation': {
        const all = row.value.split('|').map(list);
        assert.deepEqual(series(all[0] ?? [], (x) => fn.nextPermutation(x)), all);
        break;
      }
      case 'inverse':
        assert.deepEqual(fn.inverse(range(a0)), column(row.value));
        break;
      case 'compose':
        assert.deepEqual(fn.compose(range(a0), range(a1)), column(row.value));
        break;
      case 'inversions':
        assert.equal(fn.inversions(range(a0)), whole(row.value));
        assert.equal(fn.isEven(range(a0)), BigInt(row.value) % 2n === 0n);
        break;
      case 'cycle_type':
        assert.deepEqual(fn.cycleType(range(a0)), column(row.value));
        break;
      case 'order':
        assert.equal(fn.order(range(a0)), whole(row.value));
        break;
      case 'combination_rank': {
        const items = list(a1);
        assert.equal(fn.combinationRank(Number(a0), range(a1)), whole(row.value));
        assert.deepEqual(
          fn.combinationUnrank(Number(a0), whole(row.value), items.length),
          col(items),
        );
        break;
      }
      case 'gray_encode':
        assert.equal(fn.grayEncode(whole(a0)), whole(row.value));
        assert.equal(fn.grayDecode(whole(row.value)), whole(a0));
        break;
      case 'set_partition_rank':
        assert.equal(fn.setPartitionRank(range(a0)), whole(row.value));
        assert.deepEqual(fn.setPartitionUnrank(whole(row.value), list(a0).length), col(list(a0)));
        break;
      case 'integer_partitions': {
        const all = row.value.split('|').map(list);
        assert.deepEqual(series([Number(a0)], (x) => fn.nextIntegerPartition(x)), all);
        break;
      }
      case 'necklace_count':
        assert.equal(fn.necklaceCount(Number(a0), Number(a1)), whole(row.value));
        break;
      case 'bracelet_count':
        assert.equal(fn.braceletCount(Number(a0), Number(a1)), whole(row.value));
        break;
      case 'necklaces': {
        const all = row.value.split('|').map(list);
        const first = new Array<number>(Number(a0)).fill(0);
        assert.deepEqual(series(first, (x) => fn.nextNecklace(Number(a1), x)), all);
        break;
      }
      case 'least_rotation':
        assert.equal(fn.leastRotation(range(a0)), whole(row.value));
        break;
      case 'prufer_encode': {
        assert.deepEqual(fn.pruferEncode(Number(a0), range(a1)), column(row.value));
        const edges = fn.pruferDecode(range(row.value)).map(([x = 0, y = 0]) => [x, y].sort());
        const given = list(a1);
        const pairs: number[][] = [];
        for (let i = 0; i + 1 < given.length; i += 2) {
          pairs.push([given[i] ?? 0, given[i + 1] ?? 0].sort());
        }
        const key = (e: number[]): string => e.join(',');
        assert.deepEqual(edges.map(key).sort(), pairs.map(key).sort());
        break;
      }
      default:
        assert.fail(`fixture function without a custom function: ${row.function}`);
    }
    replayed += 1;
  }
  assert.equal(replayed, rows.length);
  console.log(`replayed ${String(replayed)} fixture rows`);
});

await test('functions without a fixture equal the wrapper bit for bit', (): void => {
  const growth = [0, 1, 0, 2];
  assert.deepEqual(fn.nextSetPartition([growth]).flat(), wrapper.nextSetPartition(growth));
  assert.deepEqual(fn.nextCombination(5, [[0, 1, 4]]).flat(), wrapper.nextCombination(5, [0, 1, 4]));
  assert.throws(() => fn.nextCombination(5, [[2, 3, 4]]), /#N\/A/);
});

await test('invalid arguments give #NUM!', (): void => {
  assert.throws(() => fn.unrank('12x', 3), /#NUM! rank/);
  assert.throws(() => fn.grayEncode(-1), /#NUM! value/);
  assert.throws(() => fn.necklaceCount(2.5, 2), /#NUM! n/);
});
