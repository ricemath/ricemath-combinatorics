// Example test: each JavaScript example of wasm/js/README.md runs unchanged after npm install.
// npm pack the package, unpack it to node_modules/@ricemath/combinatorics/ of an empty folder,
// write each JavaScript example to a file there, run it with node and compare its output with the
// output block that follows it. An example for web pages (the line before says "browser" or
// "web page") is not started; the count of such examples is printed.
// Run: node wasm/tests/examples.mjs   (build wasm/js/combinatorics.wasm first)
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { test } from 'node:test';

const root = fileURLToPath(new URL('../../', import.meta.url));

// Fenced blocks of the page: language, body, the line before the block, and the block after it
// when that block follows with only blank lines or a line that ends in ':' between them.
function blocksOf(markdown) {
  const lines = markdown.split('\n');
  const found = [];
  for (let i = 0; i < lines.length; i++) {
    const open = /^```(\w*)\s*$/.exec(lines[i]);
    if (!open) continue;
    const body = [];
    let j = i + 1;
    while (j < lines.length && !/^```\s*$/.test(lines[j])) body.push(lines[j++]);
    let before = '';
    for (let k = i - 1; k >= 0; k--) {
      if (lines[k].trim() !== '') {
        before = lines[k];
        break;
      }
    }
    found.push({ lang: open[1], code: body.join('\n'), before, start: i, end: j });
    i = j;
  }
  return found;
}

// The output block of example `index`: the next block, a text block, when only blank lines or one
// line ending in ':' lie between the two. Otherwise the example has no output block (null).
function outputAfter(blocks, index, markdown) {
  const next = blocks[index + 1];
  if (!next || next.lang !== 'text') return null;
  const lines = markdown.split('\n');
  const gap = lines.slice(blocks[index].end + 1, next.start).filter((l) => l.trim() !== '');
  if (gap.length > 1) return null;
  if (gap.length === 1 && !gap[0].trimEnd().endsWith(':')) return null;
  return next.code;
}

test('each JavaScript example of the npm page runs after npm install', () => {
  const readme = readFileSync(join(root, 'wasm/js/README.md'), 'utf8');
  const blocks = blocksOf(readme);
  const examples = [];
  let webOnly = 0;
  blocks.forEach((b, index) => {
    if (b.lang !== 'js' && b.lang !== 'javascript') return;
    if (/browser|web page/i.test(b.before)) {
      webOnly++;
      return;
    }
    examples.push({ code: b.code, expected: outputAfter(blocks, index, readme) });
  });
  console.log(`examples started: ${examples.length}; web-page examples not started: ${webOnly}`);
  assert.ok(examples.length > 0, 'the page has at least one JavaScript example');

  const out = mkdtempSync(join(tmpdir(), 'rc-npm-examples-'));
  const pack = join(out, 'pack');
  mkdirSync(pack);
  execFileSync('npm', ['pack', '--pack-destination', pack], {
    cwd: join(root, 'wasm/js'),
    stdio: 'pipe',
  });
  const tarball = readdirSync(pack).find((f) => f.endsWith('.tgz'));
  assert.ok(tarball, 'npm pack made a tarball');

  const folder = join(out, 'user');
  const modules = join(folder, 'node_modules/@ricemath/combinatorics');
  mkdirSync(modules, { recursive: true });
  execFileSync('tar', ['-xzf', join(pack, tarball), '-C', modules, '--strip-components=1']);

  examples.forEach((example, n) => {
    const file = join(folder, `example-${n + 1}.mjs`);
    writeFileSync(file, example.code + '\n');
    const stdout = execFileSync(process.execPath, [file], { cwd: folder, encoding: 'utf8' });
    if (example.expected !== null) {
      assert.equal(stdout.trimEnd(), example.expected.trimEnd(), `example ${n + 1} output`);
    }
  });
});
