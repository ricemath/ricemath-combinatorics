// Replays tests/fixtures/values.tsv through the JavaScript module and checks the other rules.
// Run: node wasm/tests/replay.mjs   (build wasm/js/combinatorics.wasm first)
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import * as rc from '../js/index.js';

const root = fileURLToPath(new URL('../../', import.meta.url));
const wasmBytes = readFileSync(`${root}wasm/js/combinatorics.wasm`);
await rc.init(wasmBytes);

const rows = (fn) =>
  readFileSync(`${root}tests/fixtures/values.tsv`, 'utf8')
    .split('\n')
    .slice(2)
    .map((l) => l.split('\t'))
    .filter((c) => c[0] === fn)
    .map((c) => [c[1], c[3]]);
const list = (t) => (t === '' ? [] : t.split(',').map(Number));
const join = (a) => a.join(',');
let checked = 0;
const eq = (got, want, what) => {
  assert.equal(String(got), want, what);
  checked += 1;
};

// 1. Coverage: each public function of the Rust crate has a JavaScript function and a type.
const camel = (s) => s.replace(/_(\w)/g, (_, c) => c.toUpperCase());
const dts = readFileSync(`${root}wasm/js/index.d.ts`, 'utf8');
const names = new Set();
for (const file of ['arithmetic', 'combination', 'gray', 'necklace', 'partition', 'permutation', 'tree']) {
  const text = readFileSync(`${root}src/${file}.rs`, 'utf8');
  for (const m of text.matchAll(/^pub (?:const )?fn (\w+)/gm)) {
    names.add(file === 'permutation' && ['rank', 'unrank'].includes(m[1]) ? `permutation_${m[1]}` : m[1]);
  }
}
assert.ok(names.size >= 24, `found ${names.size} public functions`);
for (const n of names) {
  const js = camel(n);
  assert.equal(typeof rc[js], 'function', `no JavaScript function for ${n}`);
  assert.match(dts, new RegExp(`export declare function ${js}\\(`), `no type for ${n}`);
}

// 2. Fixtures: the same results as the Rust results.
for (const [a, v] of rows('permutation_rank')) {
  const p = list(a);
  eq(rc.permutationRank(p), v, `permutation_rank ${a}`);
  eq(join(rc.permutationUnrank(BigInt(v), p.length)), a, `permutation_unrank ${v}`);
}
for (const [a, v] of rows('order')) eq(rc.order(list(a)), v, `order ${a}`);
for (const [a, v] of rows('inversions')) eq(rc.inversions(list(a)), v, `inversions ${a}`);
for (const [a, v] of rows('inverse')) eq(join(rc.inverse(list(a))), v, `inverse ${a}`);
for (const [a, v] of rows('compose')) {
  const [p, q] = a.split(';');
  eq(join(rc.compose(list(p), Int32Array.from(list(q)))), v, `compose ${a}`);
}
for (const [a, v] of rows('cycle_type')) eq(join(rc.cycleType(list(a))), v, `cycle_type ${a}`);
for (const [a, v] of rows('gray_encode')) {
  const code = rc.grayEncode(BigInt(a));
  eq(code, v, `gray_encode ${a}`);
  eq(rc.grayDecode(code), a, `gray_decode ${v}`);
}
for (const [a, v] of rows('set_partition_rank')) {
  const g = list(a);
  eq(rc.setPartitionRank(g), v, `set_partition_rank ${a}`);
  eq(join(rc.setPartitionUnrank(BigInt(v), g.length)), a, `set_partition_unrank ${v}`);
}
for (const [a, v] of rows('combination_rank')) {
  const [n, items] = a.split(';');
  eq(rc.combinationRank(Number(n), list(items)), v, `combination_rank ${a}`);
  eq(join(rc.combinationUnrank(Number(n), BigInt(v), list(items).length)), items, `combination_unrank ${a}`);
}
for (const [a, v] of rows('necklace_count')) eq(rc.necklaceCount(...a.split(';').map(Number)), v, `necklace_count ${a}`);
for (const [a, v] of rows('bracelet_count')) eq(rc.braceletCount(...a.split(';').map(Number)), v, `bracelet_count ${a}`);
for (const [a, v] of rows('least_rotation')) eq(rc.leastRotation(list(a)), v, `least_rotation ${a}`);
for (const [a, v] of rows('next_permutation')) {
  let items = list(a).sort((x, y) => x - y);
  const seen = [];
  while (items !== null) {
    seen.push(join(items));
    items = rc.nextPermutation(items);
  }
  eq(seen.join('|'), v, `next_permutation ${a}`);
}
for (const [a, v] of rows('integer_partitions')) {
  let parts = [Number(a)];
  const seen = [];
  while (parts !== null) {
    seen.push(join(parts));
    parts = rc.nextIntegerPartition(parts);
  }
  eq(seen.join('|'), v, `integer_partitions ${a}`);
}
for (const [a, v] of rows('necklaces')) {
  const [n, k] = a.split(';').map(Number);
  let word = new Array(n).fill(0);
  const seen = [];
  while (word !== null) {
    seen.push(join(word));
    word = rc.nextNecklace(k, word);
  }
  eq(seen.join('|'), v, `necklaces ${a}`);
}
const norm = (e) => {
  const pairs = [];
  for (let i = 0; i < e.length; i += 2) pairs.push([Math.min(e[i], e[i + 1]), Math.max(e[i], e[i + 1])].join('-'));
  return pairs.sort().join(' ');
};
for (const [a, v] of rows('prufer_encode')) {
  const [n, edges] = a.split(';');
  const code = rc.pruferEncode(Number(n), list(edges));
  eq(join(code), v, `prufer_encode ${a}`);
  eq(norm(rc.pruferDecode(code)), norm(list(edges)), `prufer_decode ${v}`);
}
assert.ok(checked > 1000, `only ${checked} fixture checks`);
// A set partition walk and a combination walk have no fixture rows: check their ends.
assert.deepEqual(rc.nextSetPartition([0, 0, 0]), [0, 0, 1]);
assert.equal(rc.nextSetPartition([0, 1, 2]), null);
assert.deepEqual(rc.nextCombination(4, [0, 1]), [0, 2]);
assert.equal(rc.nextCombination(4, [2, 3]), null);
assert.equal(rc.isEven([1, 0, 2]), false);
assert.equal(rc.isEven([0, 1, 2]), true);

// 3. Errors: an exception names the kind, the argument and the reason.
const reject = (fn, kind, argument) =>
  assert.throws(fn, (e) => {
    assert.ok(e instanceof rc.CombinatoricsError);
    assert.equal(e.kind, kind);
    assert.equal(e.argument, argument);
    assert.ok(e.reason.length > 0);
    return true;
  });
reject(() => rc.permutationRank([0, 0, 1]), 'invalid_input', 'permutation');
reject(() => rc.combinationRank(3, [2, 1]), 'invalid_input', 'items');
reject(() => rc.setPartitionRank([0, 2]), 'invalid_input', 'growth');
reject(() => rc.compose([0, 1], [0]), 'length', 'q');
reject(() => rc.inverse([-1]), 'invalid_input', 'p');
reject(() => rc.inverse([1.5]), 'invalid_input', 'p');
reject(() => rc.grayEncode(1n << 64n), 'invalid_input', 'value');
reject(() => rc.permutationUnrank(1n << 128n, 3), 'invalid_input', 'rank');
reject(() => rc.necklaceCount(2 ** 40, 2 ** 40), 'invalid_input', 'n');
assert.deepEqual(rc.inverse(Uint8Array.from([1, 2, 0])), [2, 0, 1]);
assert.equal(rc.grayEncode(2n ** 63n + 5n) > 2n ** 53n, true);

// 4. Memory: after many calls, also failing calls, the module has not grown.
const { instance } = await WebAssembly.instantiate(wasmBytes, {});
const x = instance.exports;
const call = () => {
  x.rmc_reserve(4000);
  x.rmc_call(999, 0, 0);
  x.rmc_release();
};
call();
const before = x.memory.buffer.byteLength;
for (let i = 0; i < 2000; i += 1) call();
assert.equal(x.memory.buffer.byteLength, before, 'memory grew');

// 5. The package file has the version of Cargo.toml and both licences.
const pkg = JSON.parse(readFileSync(`${root}wasm/js/package.json`, 'utf8'));
const cargo = readFileSync(`${root}wasm/Cargo.toml`, 'utf8').match(/^version = "([^"]+)"/m)?.[1];
assert.equal(pkg.version, cargo);
assert.equal(pkg.license, 'MIT OR Apache-2.0');
for (const f of ['index.js', 'index.d.ts', 'combinatorics.wasm']) assert.ok(pkg.files.includes(f));

console.log(`wasm replay ok: ${checked} fixture checks`);
