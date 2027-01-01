// Replay corruption scenarios use only the current invocation's outputs.
import assert from 'node:assert/strict';
import { readFileSync, writeFileSync } from 'node:fs';
import { spawnSync } from 'node:child_process';

const root = new URL('../../target/blood/', import.meta.url);
const lines = readFileSync(new URL('table.tsv', root), 'utf8').trimEnd().split('\n');
const run = (name, rows) => {
  const file = new URL(`${name}.tsv`, root);
  writeFileSync(file, `${rows.join('\n')}\n`);
  return spawnSync(new URL('replay', root).pathname, [file.pathname], {
    encoding: 'utf8', timeout: 55000, maxBuffer: 1024 * 1024,
  });
};
const valid = run('valid', lines);
assert.equal(valid.status, 0, valid.stdout + valid.stderr);
assert.match(valid.stdout + valid.stderr, new RegExp(`compared ${lines.length} lines`));
process.stdout.write(valid.stdout + valid.stderr);
const change = [...lines];
const changedIndex = change.findIndex(line => line.startsWith('gray_encode\t'));
assert.ok(changedIndex >= 0);
const fields = change[changedIndex].split('\t');
fields[fields.length - 1] = (BigInt(fields.at(-1)) ^ 1n).toString();
change[changedIndex] = fields.join('\t');
const unknown = [...lines];
unknown[0] = unknown[0].replace(/^[^\t]+/, 'unknown_function');
for (const [name, rows] of [
  ['removed', lines.slice(1)], ['duplicated', [...lines, lines[0]]],
  ['changed-bit', change], ['unknown', unknown],
  ['absent-function', lines.filter(line => !line.startsWith('gray_encode\t'))],
  ['absent-arithmetic', lines.filter(line => !line.startsWith('inverse\t'))],
  ['absent-partition', lines.filter(line => !line.startsWith('set_partition_rank\t'))],
]) {
  const result = run(name, rows);
  assert.notEqual(result.status, 0, `${name}: accepted corruption`);
  assert.equal(result.error, undefined, `${name}: replay did not finish`);
  assert.match(result.stdout + result.stderr, /^ERROR: the Blood functions and the table/m);
  process.stdout.write(`Blood replay rejects ${name}: ok\n`);
}
