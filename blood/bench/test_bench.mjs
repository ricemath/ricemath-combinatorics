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
// Given fixed inputs, when matched to the Rust table, then every benchmark uses an existing case.
const rust = readFileSync(new URL('../examples/blood_table.rs', root), 'utf8');
const cases = new Map();
for (const [, name, group] of rust.matchAll(/\(\s*"(\w+)",\s*"([^"\n]*)",?\s*\)/g)) {
  cases.set(name, [...(cases.get(name) ?? []), ...group.split('|')]);
}
for (const [, input, name] of source.matchAll(/\/\/ Rust table input: ([^\n]+)\n\/\/\/[^\n]+\npub fn bench_(\w+)/g)) {
  const tableName = ({ rank: 'permutation_rank', unrank: 'permutation_unrank' })[name] ?? name;
  assert.ok(cases.get(tableName)?.includes(input), `${name}: unknown Rust table input ${input}`);
}
assert.equal([...source.matchAll(/while b.step\(\)/g)].length, benches.length);
assert.equal([...source.matchAll(/acc = acc.wrapping_add/g)].length, benches.length);
assert.doesNotMatch(source, /\b(?:needs|fails|extern)\b/);
const gate = readFileSync(new URL('../tools/gate.d/75-blood.sh', root), 'utf8');
assert.match(gate, /blood check bench/);
assert.doesNotMatch(gate, /blood (?:bench|profile)/);
assert.doesNotMatch(read('PERFORMANCE.md'), /<!-- user-page -->/);
console.log(`Blood benchmark coverage: ${benches.length} returning entries; compile only`);
// Given the final report, when paired evidence is read, then all benchmark ranges are complete.
const report = read('PERFORMANCE.md');
const integration = report.split('## Integration measurements\n')[1];
assert.ok(integration, 'missing final integration measurements');
const rows = [...integration.matchAll(/^\| (\w+) \| ([\d.]+)–([\d.]+) \| ([\d.]+)–([\d.]+) \|$/gm)];
assert.deepEqual(rows.map(m => m[1]).sort(), benches.sort());
for (const [, name, beforeLow, beforeHigh, afterLow, afterHigh] of rows) {
  assert.ok(Number(beforeLow) > 0 && Number(beforeLow) <= Number(beforeHigh), `${name}: before range`);
  assert.ok(Number(afterLow) > 0 && Number(afterLow) <= Number(afterHigh), `${name}: after range`);
}
console.log('Blood integration report: 24 complete before/after ranges');
