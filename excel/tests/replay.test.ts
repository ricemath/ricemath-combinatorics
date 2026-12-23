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
const num = (row: FixtureRow, index: number): number => Number(arg(row, index));

/** Wrapper members, each with its custom function (an export of `functions.ts`). */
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

/** Lists a series with a successor function until it gives #N/A. */
function series(first: number[], next: (items: number[][]) => number[][]): number[][] {
  const all = [first];
  let current = first;
  for (;;) {
    try {
      current = next(col(current)).flat();
    } catch (error) {
      assert.match(String(error), /#N\/A/);
      return all;
    }
    all.push(current);
  }
}

function edgeKeys(flat: number[]): string[] {
  const result: string[] = [];
  for (let i = 0; i + 1 < flat.length; i += 2) {
    result.push([flat[i] ?? 0, flat[i + 1] ?? 0].sort((a, b) => a - b).join(','));
  }
  return result.sort();
}

type Check = (r: FixtureRow) => void;
const same = (actual: unknown, expected: unknown): void => {
  assert.deepEqual(actual, expected);
};
const all = (r: FixtureRow): number[][] => r.value.split('|').map(list);

const CHECKS: Record<string, Check> = {
  permutation_rank: (r) => {
    same(fn.rank(range(arg(r, 0))), whole(r.value));
    same(fn.unrank(whole(r.value), list(arg(r, 0)).length), column(arg(r, 0)));
  },
  next_permutation: (r) => {
    same(
      series(all(r)[0] ?? [], (x) => fn.nextPermutation(x)),
      all(r),
    );
  },
  inverse: (r) => {
    same(fn.inverse(range(arg(r, 0))), column(r.value));
  },
  compose: (r) => {
    same(fn.compose(range(arg(r, 0)), range(arg(r, 1))), column(r.value));
  },
  inversions: (r) => {
    same(fn.inversions(range(arg(r, 0))), whole(r.value));
    same(fn.isEven(range(arg(r, 0))), BigInt(r.value) % 2n === 0n);
  },
  cycle_type: (r) => {
    same(fn.cycleType(range(arg(r, 0))), column(r.value));
  },
  order: (r) => {
    same(fn.order(range(arg(r, 0))), whole(r.value));
  },
  combination_rank: (r) => {
    same(fn.combinationRank(num(r, 0), range(arg(r, 1))), whole(r.value));
    same(
      fn.combinationUnrank(num(r, 0), whole(r.value), list(arg(r, 1)).length),
      column(arg(r, 1)),
    );
  },
  gray_encode: (r) => {
    same(fn.grayEncode(whole(arg(r, 0))), whole(r.value));
    same(fn.grayDecode(whole(r.value)), whole(arg(r, 0)));
  },
  set_partition_rank: (r) => {
    same(fn.setPartitionRank(range(arg(r, 0))), whole(r.value));
    same(fn.setPartitionUnrank(whole(r.value), list(arg(r, 0)).length), column(arg(r, 0)));
  },
  integer_partitions: (r) => {
    same(
      series([num(r, 0)], (x) => fn.nextIntegerPartition(x)),
      all(r),
    );
  },
  necklace_count: (r) => {
    same(fn.necklaceCount(num(r, 0), num(r, 1)), whole(r.value));
  },
  bracelet_count: (r) => {
    same(fn.braceletCount(num(r, 0), num(r, 1)), whole(r.value));
  },
  necklaces: (r) => {
    const first = new Array<number>(num(r, 0)).fill(0);
    same(
      series(first, (x) => fn.nextNecklace(num(r, 1), x)),
      all(r),
    );
  },
  least_rotation: (r) => {
    same(fn.leastRotation(range(arg(r, 0))), whole(r.value));
  },
  prufer_encode: (r) => {
    same(fn.pruferEncode(num(r, 0), range(arg(r, 1))), column(r.value));
    same(edgeKeys(fn.pruferDecode(range(r.value)).flat()), edgeKeys(list(arg(r, 1))));
  },
};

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
    assert.equal(row.error, '', `error rows are not in the fixtures: ${row.function}`);
    const check = CHECKS[row.function];
    assert.ok(check !== undefined, `fixture function without a custom function: ${row.function}`);
    check(row);
    replayed += 1;
  }
  assert.equal(replayed, rows.length);
  console.log(`replayed ${String(replayed)} fixture rows`);
});

await test('functions without a fixture equal the wrapper bit for bit', (): void => {
  const growth = [0, 1, 0, 2];
  assert.deepEqual(fn.nextSetPartition([growth]).flat(), wrapper.nextSetPartition(growth));
  assert.deepEqual(
    fn.nextCombination(5, [[0, 1, 4]]).flat(),
    wrapper.nextCombination(5, [0, 1, 4]),
  );
  assert.throws(() => fn.nextCombination(5, [[2, 3, 4]]), /#N\/A/);
});

await test('invalid arguments give #NUM!', (): void => {
  assert.throws(() => fn.unrank('12x', 3), /#NUM! rank/);
  assert.throws(() => fn.grayEncode(-1), /#NUM! value/);
  assert.throws(() => fn.necklaceCount(2.5, 2), /#NUM! n/);
});
