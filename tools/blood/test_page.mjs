// Page changes and uncovered Rust exports must fail the Blood step.
import assert from 'node:assert/strict';
import { cpSync, mkdtempSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const repo = new URL('../../', import.meta.url).pathname;
const root = mkdtempSync(join(tmpdir(), 'blood-page-'));
mkdirSync(join(root, 'tools/blood'), { recursive: true });
for (const path of ['tools/blood/check_page.py', 'tools/blood/check_native.py', 'blood', 'src']) {
  cpSync(join(repo, path), join(root, path), {
    recursive: true, filter: p => !p.split('/').includes('.blood'),
  });
}
const run = (args = []) => spawnSync('python3', ['-I', 'tools/blood/check_page.py', ...args], {
  cwd: root, encoding: 'utf8', timeout: 5000,
});
assert.equal(run().status, 0);
const mutate = (path, edit, message) => {
  const file = join(root, path);
  const before = readFileSync(file, 'utf8');
  writeFileSync(file, edit(before));
  const result = run();
  writeFileSync(file, before);
  assert.equal(result.status, 1, result.stdout + result.stderr);
  assert.ok(result.stdout.includes(message), result.stdout);
};
mutate('blood/example/main.blood', s => `${s}\n// changed\n`, 'example code');
mutate('blood/README.md', s => s.replace('pre-alpha', 'stable'), 'pre-alpha');
mutate('blood/README.md', s => s.replace('0.0.25 only', '0.0.26 only'), '0.0.25 only');
mutate('src/gray.rs', s => `${s}\npub const fn missing_port() {}\n`, 'missing_port');
mutate('src/gray.rs', s => `${s}\npub fn missing_generic<T>() {}\n`, 'missing_generic');
mutate('blood/README.md', s => s.replace('Not in this language:', 'Omitted:'), 'Not in this language:');
for (const suffix of ['_ratio', '_i64', '_u', '_propagate']) {
  mutate('blood/README.md', s => s.replace('`' + suffix + '`', '`not_a_form`'), suffix);
}
mutate('blood/README.md', s => s.replaceAll('COMPILER-BUGS.md', 'report.md'), 'compiler fault');
mutate('blood/combinatorics/gray.blood', s => `// Not ported: absent_port: compiler limit\n${s}`, 'absent_port');
const output = join(root, 'output.txt');
const page = readFileSync(join(root, 'blood/README.md'), 'utf8');
const expected = page.match(/Output:\s*```text\n([\s\S]*?)```/)[1];
writeFileSync(output, expected);
assert.equal(run(['--output', output]).status, 0);
writeFileSync(output, `${expected}unexpected\n`);
assert.equal(run(['--output', output]).status, 1);
process.stdout.write('Blood page, example and public-name mutation checks: ok\n');
