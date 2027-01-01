// Given the public computing API, when benchmarks are inspected, then each has one returning entry.
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
const root = new URL('../', import.meta.url);
const read = path => readFileSync(new URL(path, root), 'utf8');
const names = readdirSync(new URL('combinatorics/', root))
  .filter(n => n.endsWith('.blood') && !n.endsWith('_tests.blood'))
  .flatMap(n => [...read(`combinatorics/${n}`).matchAll(/pub fn (\w+)[<(]/g)].map(m => m[1]))
  .filter(n => n !== 'Error');
const source = read('bench/benchmarks.blood');
const benches = [...source.matchAll(/pub fn bench_(\w+)\(mut b: std.perf.Bencher\) -> u64/g)].map(m => m[1]);
assert.deepEqual(benches.sort(), names.sort());
assert.ok(benches.length <= 40);
assert.equal([...source.matchAll(/while b.step\(\)/g)].length, benches.length);
assert.equal([...source.matchAll(/acc = acc.wrapping_add/g)].length, benches.length);
assert.doesNotMatch(source, /\b(?:needs|fails|extern)\b/);
const gate = readFileSync(new URL('../../tools/gate.d/75-blood.sh', root), 'utf8');
assert.match(gate, /blood check bench/);
assert.doesNotMatch(gate, /blood (?:bench|profile)/);
assert.doesNotMatch(read('PERFORMANCE.md'), /<!-- user-page -->/);
console.log(`Blood benchmark coverage: ${benches.length} returning entries; compile only`);
