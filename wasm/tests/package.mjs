// Package test: npm pack, unpack offline, load the module from the unpacked package.
// Run: node --test wasm/tests/package.mjs   (build wasm/js/combinatorics.wasm first)
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, readdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { test } from 'node:test';

const root = fileURLToPath(new URL('../../', import.meta.url));

test('the packed package loads and answers', async () => {
  const out = mkdtempSync(join(tmpdir(), 'rc-npm-'));
  execFileSync('npm', ['pack', '--pack-destination', out], {
    cwd: join(root, 'wasm/js'),
    stdio: 'pipe',
  });
  const tarball = readdirSync(out).find((f) => f.endsWith('.tgz'));
  assert.ok(tarball, 'npm pack made a tarball');
  execFileSync('tar', ['-xzf', join(out, tarball), '-C', out]);
  const pkg = join(out, 'package');
  const names = readdirSync(pkg);
  for (const f of ['index.js', 'index.d.ts', 'combinatorics.wasm', 'LICENSE-MIT', 'LICENSE-APACHE']) {
    assert.ok(names.includes(f), `${f} is in the package`);
  }
  const rc = await import(pathToFileURL(join(pkg, 'index.js')).href);
  rc.initSync(readFileSync(join(pkg, 'combinatorics.wasm')));
  assert.equal(rc.permutationRank([1, 0, 2]), 2n);
  assert.equal(rc.necklaceCount(6, 2), 14n);
});
