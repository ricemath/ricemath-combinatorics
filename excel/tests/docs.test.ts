import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

const wasmPath = process.env.RICEMATH_COMBINATORICS_WASM;
const root = (path: string): string => fileURLToPath(new URL(`../../${path}`, import.meta.url));
const doc = readFileSync(root('docs/excel.md'), 'utf8');
const MARKER = '<!-- expected output of excel/examples/example.ts -->';

/** The text of the first fenced block with a language that follows a position. */
function block(language: string, from: number): string {
  const open = `\`\`\`${language}\n`;
  const start = doc.indexOf(open, from);
  assert.ok(start >= 0, `no ${language} block after position ${String(from)}`);
  const end = doc.indexOf('\n```', start + open.length);
  return doc.slice(start + open.length, end);
}

await test('the example output equals the block after the marker', async (): Promise<void> => {
  assert.ok(wasmPath !== undefined && wasmPath !== '', 'RICEMATH_COMBINATORICS_WASM is not set');
  const marker = doc.indexOf(MARKER);
  assert.ok(marker >= 0, 'marker line is missing');
  const expected = block('text', marker).split('\n');
  const actual = execFileSync(
    process.execPath,
    ['--experimental-strip-types', root('excel/examples/example.ts'), wasmPath],
    { encoding: 'utf8' },
  )
    .trimEnd()
    .split('\n');
  assert.ok(actual.length >= 5, 'the example prints too few lines');
  for (const [index, line] of actual.entries()) {
    assert.equal(expected[index], line, `line ${String(index + 1)} of the output differs`);
  }
  assert.equal(expected.length, actual.length, 'the number of output lines differs');
  await Promise.resolve();
});

await test('the ts block equals the example source', async (): Promise<void> => {
  const source = readFileSync(root('excel/examples/example.ts'), 'utf8').trimEnd();
  assert.equal(block('ts', doc.indexOf(MARKER)), source);
  await Promise.resolve();
});

await test('the document names every id of functions.json', async (): Promise<void> => {
  const json = JSON.parse(readFileSync(root('excel/generated/functions.json'), 'utf8')) as {
    functions: { id: string }[];
  };
  assert.ok(json.functions.length > 0, 'functions.json has no function');
  for (const { id } of json.functions) {
    assert.ok(doc.includes(`COMBINATORICS.${id}\``), `docs/excel.md does not name ${id}`);
  }
  await Promise.resolve();
});

await test('the document has the sections and no open work mark', async (): Promise<void> => {
  for (const title of [
    'Install',
    'Functions',
    'Errors',
    'How it works',
    'Example',
    'Technical notes',
  ]) {
    assert.ok(doc.includes(`\n## ${title}\n`), `section ${title} is missing`);
  }
  assert.ok(doc.includes('\n### Lint and tests\n'), 'section Lint and tests is missing');
  assert.ok(
    doc.includes('Do these steps by hand'),
    'sideload steps are not marked as manual steps',
  );
  assert.ok(!/todo/i.test(doc), 'the document has a to-do mark');
  await Promise.resolve();
});
