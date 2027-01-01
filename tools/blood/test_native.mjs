// Mutations prove that each native boundary rule rejects the offending file.
import assert from 'node:assert/strict';
import { cpSync, mkdtempSync, readFileSync, writeFileSync, mkdirSync, readdirSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const repo = new URL('../../', import.meta.url).pathname;
const root = mkdtempSync(join(tmpdir(), 'blood-native-'));
mkdirSync(join(root, 'tools', 'blood'), { recursive: true });
mkdirSync(join(root, 'tools', 'gate.d'), { recursive: true });
cpSync(join(repo, 'tools/gate.d/75-blood.sh'), join(root, 'tools/gate.d/75-blood.sh'));
cpSync(join(repo, 'tools/blood/check_native.py'), join(root, 'tools/blood/check_native.py'));
cpSync(join(repo, 'Cargo.toml'), join(root, 'Cargo.toml'));
cpSync(join(repo, 'blood'), join(root, 'blood'), {
  recursive: true, filter: p => !p.split('/').includes('.blood'),
});
const run = (args = [], input = '') => spawnSync('python3', ['-I', 'tools/blood/check_native.py', ...args], {
  cwd: root, encoding: 'utf8', input, timeout: 5000,
});
assert.equal(run().status, 0);
const mutate = (path, edit) => {
  const full = join(root, path);
  const before = readFileSync(full, 'utf8');
  writeFileSync(full, edit(before));
  const result = run();
  writeFileSync(full, before);
  assert.equal(result.status, 1, `${path}: mutation passed: ${result.stdout} ${result.stderr}`);
  assert.ok(result.stdout.includes(path), result.stdout);
};
for (const path of ['blood/combinatorics/package.blood', 'blood/check/package.blood', 'blood/example/package.blood', 'blood/bench/package.blood']) {
  mutate(path, s => s.replace('Package {', 'Package { ffi: []'));
}
for (const declaration of ['extern fn bad()', 'extern service Bad {}']) {
  for (const path of ['blood/check/main.blood', 'blood/example/main.blood', 'blood/bench/benchmarks.blood']) {
    mutate(path, s => `${s}\n${declaration}\n`);
  }
}
for (const name of 'exp exp2 expm1 ln log1p log2 log10 pow sin cos sin_cos tan asin acos atan atan2 sinh cosh tanh cbrt hypot erf erfc'.split(' ')) {
  mutate('blood/combinatorics/gray.blood', s => `${s}\npriv fn bad() { std.f64.${name}(1) }\n`);
}
mutate('blood/combinatorics/gray.blood', s => `${s}\npriv fn bad() needs { std.sys.Fs } {}\n`);
for (const [from, to] of [['0.1.0', '0.1.1'], ['caps: []', 'caps: [.Fs]'], ['caps: []', 'caps: [] deps: []'], ['caps: []', 'caps: [] test_deps: []']]) {
  mutate('blood/combinatorics/package.blood', s => s.replace(from, to));
}
mutate('blood/workspace.blood', s => s.replace(', toolchain: "0.0.25"', ''));
// Comments must not be mistaken for forbidden declarations or calls.
const gray = join(root, 'blood/combinatorics/gray.blood');
writeFileSync(gray, `${readFileSync(gray, 'utf8')}\n// extern fn std.sys.Fs exp(1)\n`);
assert.equal(run().status, 0);
const countTests = dir => readdirSync(dir, { withFileTypes: true }).reduce((n, e) => {
  if (e.name === '.blood') return n;
  const file = join(dir, e.name);
  return n + (e.isDirectory() ? countTests(file) : e.name.endsWith('.blood')
    ? [...readFileSync(file, 'utf8').matchAll(/^\s*test\s+"/gm)].length : 0);
}, 0);
const count = countTests(join(root, 'blood'));
for (const [summary, status] of [
  [`picked=${count} executed=${count} passed=${count} failed=0 skipped=0 refused=0`, 0],
  [`picked=${count} executed=0 passed=0 failed=0 skipped=0 refused=0 cached=${count}`, 1],
  [`picked=${count} executed=${count} passed=${count} failed=0 skipped=1 refused=0`, 1],
  [`picked=${count} executed=${count} passed=${count} failed=0 skipped=0 refused=1`, 1],
  ['picked=0 executed=0 passed=0 failed=0 skipped=0 refused=0', 1],
]) assert.equal(run(['--live'], summary).status, status);
process.stdout.write('Blood native boundary mutation checks: ok\n');
// A PATH without blood must stop the step before it can print a pass or a skip.
const absent = spawnSync('/bin/bash', ['-c',
  'set -euo pipefail; step() { :; }; have() { command -v "$1" >/dev/null; }; . "$1"',
  'bash', join(repo, 'tools/gate.d/75-blood.sh')], {
  env: { PATH: root }, encoding: 'utf8', timeout: 5000,
});
assert.equal(absent.status, 1);
assert.match(absent.stdout + absent.stderr, /MISSING TOOL: blood/);
assert.doesNotMatch(absent.stdout + absent.stderr, /skip|pass/i);
process.stdout.write('Blood missing compiler check: ok\n');
// Inventories must remain complete even if their source is edited independently.
mutate('blood/check/cases.blood', s => s.split('\n').filter(line => !line.includes('gray_encode\\t')).join('\n'));
mutate('blood/check/cases.blood', s => s.replace('gray_encode\\t', 'unknown_function\\t'));
mutate('blood/check/cases.blood', s => s.replace('"0|1|2|3|4|5"', '"0|0|2|3|4|5"'));
process.stdout.write('Blood case inventory mutation checks: ok\n');

// Partition declarations must take part in inventory completeness checks.
mutate('blood/check/cases.blood', s => s.split('\n').filter(line => !line.includes('set_partition_rank\\t')).join('\n'));
mutate('blood/check/cases.blood', s => s.replace('next_integer_partition\\t', 'unknown_partition\\t'));
process.stdout.write('Blood partition inventory mutation checks: ok\n');

// Arithmetic declarations must take part in inventory completeness checks.
mutate('blood/check/cases.blood', s => s.split('\n').filter(line => !line.includes('inverse\\t')).join('\n'));
mutate('blood/check/cases.blood', s => s.replace('order\\t', 'unknown_arithmetic\\t'));
process.stdout.write('Blood arithmetic inventory mutation checks: ok\n');

// Each public function of the three modules must reach replay; fixtures use input fields only.
const inventory = readFileSync(join(repo, 'blood/check/cases.blood'), 'utf8');
const inputs = new Map();
for (const [, group, name] of inventory.matchAll(/for args in "([^"\n]*)"\.split\("\|"\) \{ keys\.push\("(\w+)\\t\$args"\)/g)) {
  inputs.set(name, [...(inputs.get(name) ?? []), ...group.split('|')]);
}
for (const module of ['necklace', 'partition', 'arithmetic']) {
  const source = readFileSync(join(repo, `src/${module}.rs`), 'utf8');
  for (const [, name] of source.matchAll(/pub fn (\w+)/g)) {
    assert.ok((inputs.get(name)?.length ?? 0) >= 3, `${name}: missing replay cases`);
  }
}
const fixtureFunctions = new Set(['least_rotation', 'necklace_count', 'bracelet_count',
  'set_partition_rank', 'inverse', 'compose', 'inversions', 'cycle_type', 'order']);
for (const line of readFileSync(join(repo, 'tests/fixtures/values.tsv'), 'utf8').split('\n')) {
  const [name, args] = line.split('\t');
  if (!fixtureFunctions.has(name)) continue;
  assert.ok(inputs.get(name).some(input => input === args || input.startsWith(`${args};`)),
    `${name}: missing fixture input ${args}`);
}
process.stdout.write('Blood three-module function and fixture input coverage: ok\n');

for (const command of ['cargo build -p ricemath-combinatorics-capi',
  'cc example.c -lricemath_combinatorics', 'export LD_LIBRARY_PATH=target/release',
  'blood build example.main target/release/library.a']) {
  mutate('tools/gate.d/75-blood.sh', s => `${s}\n${command}\n`);
}
process.stdout.write('Blood gate rejects foreign library builds and paths: ok\n');
