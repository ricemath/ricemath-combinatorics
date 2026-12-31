// Check assistant metadata and the packaged resource with the focused Node runner.
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import assert from 'node:assert/strict';

const directory = mkdtempSync(join(tmpdir(), 'combinatorics-assistant-'));
const wheel = execFileSync('python3', ['-I', 'python/build_backend.py', directory], {
  encoding: 'utf8',
}).trim();
const setup = `import sys, zipfile; zipfile.ZipFile(${JSON.stringify(join(directory, wheel))}).extractall(${JSON.stringify(directory)}); sys.path.insert(0, ${JSON.stringify(directory)}); `;

for (const mode of ['--self-test', '']) {
  test(`assistant checker ${mode || 'examples and search'}`, { timeout: 10000 }, () => {
    const code = setup + `import runpy; sys.argv = ['tools/check_assistant.py', 'pyrmathcombinatorics', ${JSON.stringify(mode)}]; runpy.run_path('tools/check_assistant.py', run_name='__main__')`;
    const output = execFileSync('python3', ['-I', '-c', code], { encoding: 'utf8' });
    assert.match(output, /assistant: good, 31 functions, 32 questions/);
  });
}

test('wheel resource and Python API tests', { timeout: 15000 }, () => {
  execFileSync('python3', ['-I', 'python/tests/run.py', join(directory, wheel)], {
    stdio: 'pipe',
  });
});

test('catalogue uses stable JSON values for iterator examples', () => {
  const data = JSON.parse(readFileSync('docs/assistant/functions.json', 'utf8'));
  for (const name of ['permutations', 'combinations', 'set_partitions', 'integer_partitions', 'necklaces']) {
    const entry = data.functions.find((item) => item.function === name);
    assert.ok(Array.isArray(entry.example.result));
    assert.ok(entry.example.result.every(Array.isArray));
  }
});
