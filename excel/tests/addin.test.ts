import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { copyFileSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const excel = fileURLToPath(new URL('..', import.meta.url));
const tool = join(excel, 'tools', 'addin.mjs');

function run(args: string[], script = tool): { status: number | null; stderr: string } {
  const result = spawnSync(process.execPath, [script, ...args], { encoding: 'utf8' });
  return { status: result.status, stderr: result.stderr };
}

interface Metadata {
  functions: { id: string }[];
}

await test('functions.json holds 24 functions and --check passes', (): void => {
  assert.equal(run(['functions-json', '--check']).status, 0);
  const meta = JSON.parse(
    readFileSync(join(excel, 'generated', 'functions.json'), 'utf8'),
  ) as Metadata;
  assert.equal(meta.functions.length, 24);
});

await test('--check fails and names the function when a @param changes', (): void => {
  const generated = join(excel, 'generated', 'functions.json');
  const original = readFileSync(generated, 'utf8');
  const dir = mkdtempSync(join(tmpdir(), 'addin-'));
  // Given an isolated add-in tree, a changed parameter must name its function on failure.
  for (const folder of ['tools', 'src', 'generated']) {
    mkdirSync(join(dir, folder));
  }
  const script = join(dir, 'tools', 'addin.mjs');
  copyFileSync(tool, script);
  copyFileSync(join(excel, 'src', 'functions.ts'), join(dir, 'src', 'functions.ts'));
  const copy = join(dir, 'generated', 'functions.json');
  writeFileSync(copy, original.replace('The permutation:', 'A changed text:'));
  const result = run(['functions-json', '--check'], script);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /function "id": "INVERSE"/);
  assert.equal(readFileSync(generated, 'utf8'), original);
  assert.equal(run(['functions-json', '--check']).status, 0);
});

await test('check-manifest passes; fails on a wrong namespace or a missing resource', (): void => {
  assert.equal(run(['check-manifest']).status, 0);
  const xml = readFileSync(join(excel, 'manifest.xml'), 'utf8');
  const dir = mkdtempSync(join(tmpdir(), 'addin-'));
  const bad = join(dir, 'namespace.xml');
  writeFileSync(bad, xml.replace('DefaultValue="COMBINATORICS"', 'DefaultValue="OTHER"'));
  const wrong = run(['check-manifest', bad]);
  assert.notEqual(wrong.status, 0);
  assert.match(wrong.stderr, /namespace/);
  const missing = join(dir, 'resource.xml');
  writeFileSync(missing, xml.replace('excel/src/register.js', 'excel/src/missing.js'));
  const gone = run(['check-manifest', missing]);
  assert.notEqual(gone.status, 0);
  assert.match(gone.stderr, /missing\.js/);
});

await test('the map of register.ts holds every id of functions.json and no other', (): void => {
  const meta = JSON.parse(
    readFileSync(join(excel, 'generated', 'functions.json'), 'utf8'),
  ) as Metadata;
  const source = readFileSync(join(excel, 'src', 'register.ts'), 'utf8');
  const body = /const FUNCTIONS[^\n]*= \{\n([\s\S]*?)\n\};/.exec(source)?.[1] ?? '';
  const keys = [...body.matchAll(/^\s*([A-Z_]+):/gm)].map((m) => m[1]);
  assert.deepEqual([...keys].sort(), meta.functions.map((f) => f.id).sort());
});
