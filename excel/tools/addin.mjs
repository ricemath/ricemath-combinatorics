// Add-in tool: functions-json [--check], check-manifest [file], build <out>. Node standard library only.
import { execFileSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const repo = join(root, '..');
const WASM_SOURCE = join(repo, 'wasm', 'js', 'combinatorics.wasm');
const GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const BASE_URL = 'https://localhost:3000/';
/** Files (relative to the out folder) that the build writes and a manifest may name. */
const BUILD_FILES = [
  'excel/src/functions.html',
  'excel/src/register.js',
  'excel/generated/functions.json',
  'excel/manifest.xml',
];

function fail(message) {
  process.stderr.write(`addin: ${message}\n`);
  process.exit(1);
}

/** Maps a TypeScript type to the metadata type and dimensionality. */
function metaType(tsType) {
  const text = tsType.trim();
  if (text === 'number[][]') return { type: 'number', dimensionality: 'matrix' };
  if (text === 'number') return { type: 'number', dimensionality: 'scalar' };
  if (text === 'boolean') return { type: 'boolean', dimensionality: 'scalar' };
  if (text === 'string') return { type: 'string', dimensionality: 'scalar' };
  if (text === 'number | string') return { type: 'any', dimensionality: 'scalar' };
  return fail(`unsupported type: ${text}`);
}

/** Builds the metadata object from the text of `functions.ts`. */
export function buildMetadata(src) {
  const functions = [];
  const block =
    /\/\*\*((?:(?!\*\/)[\s\S])*?)\*\/\s*export function (\w+)\(([^)]*)\)\s*:\s*([^{]+?)\s*\{/g;
  for (const match of src.matchAll(block)) {
    const [, doc, tsName, params, result] = match;
    const lines = doc.split('\n').map((line) => line.replace(/^\s*\* ?/, '').trimEnd());
    const tagAt = lines.findIndex((line) => line.startsWith('@customfunction'));
    if (tagAt < 0) continue;
    const id = lines[tagAt].slice('@customfunction'.length).trim();
    if (id === '') fail(`${tsName}: @customfunction has no id`);
    const description = lines
      .slice(0, tagAt)
      .filter((line) => line !== '')
      .join(' ');
    if (description === '') fail(`${id}: the block has no description`);
    const texts = new Map();
    let returns = '';
    for (const line of lines) {
      const p = /^@param (\w+)(?: (.*))?$/.exec(line);
      if (p) texts.set(p[1], (p[2] ?? '').trim());
      const r = /^@returns (.*)$/.exec(line);
      if (r) returns = r[1].trim();
    }
    const parameters = [];
    const parts = params
      .split(',')
      .map((part) => part.trim())
      .filter((part) => part !== '');
    for (const raw of parts) {
      const p = /^(\w+)(\?)?\s*:\s*(.+)$/.exec(raw);
      if (!p) fail(`${id}: cannot read parameter ${raw}`);
      const text = texts.get(p[1]);
      if (text === undefined || text === '') fail(`${id}: @param ${p[1]} has no text`);
      const entry = { name: p[1], description: text, ...metaType(p[3]) };
      if (p[2]) entry.optional = true;
      parameters.push(entry);
    }
    functions.push({
      id,
      name: id,
      description,
      parameters,
      result: { ...(returns === '' ? {} : { description: returns }), ...metaType(result) },
    });
  }
  return { functions };
}

function metadataText() {
  const src = readFileSync(join(root, 'src', 'functions.ts'), 'utf8');
  return `${JSON.stringify(buildMetadata(src), null, 2)}\n`;
}

function functionsJson(check) {
  const target = join(root, 'generated', 'functions.json');
  const text = metadataText();
  if (!check) {
    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, text);
    return;
  }
  const have = existsSync(target) ? readFileSync(target, 'utf8') : '';
  if (have === text) return;
  const a = have.split('\n');
  const b = text.split('\n');
  for (let i = 0; i < Math.max(a.length, b.length); i += 1) {
    if (a[i] !== b[i]) {
      const near =
        b
          .slice(0, i + 1)
          .reverse()
          .find((line) => line.includes('"id":')) ?? '';
      fail(
        `functions.json differs at line ${String(i + 1)} (function ${near.trim()}): ` +
          `have ${JSON.stringify(a[i])}, want ${JSON.stringify(b[i])}`,
      );
    }
  }
  fail('functions.json differs');
}

function checkManifest(path = join(root, 'manifest.xml')) {
  if (!existsSync(path)) fail('manifest.xml does not exist');
  const xml = readFileSync(path, 'utf8');
  if (!/^<\?xml[^>]*\?>[\s\S]*<OfficeApp[\s\S]*<\/OfficeApp>\s*$/.test(xml)) {
    fail('manifest is not well formed');
  }
  const bare = xml.replace(/<!--[\s\S]*?-->/g, '').replace(/<\?[\s\S]*?\?>/g, '');
  const stack = [];
  for (const [, close, name, , self] of bare.matchAll(/<(\/?)([A-Za-z][\w:-]*)([^>]*?)(\/?)>/g)) {
    if (self) continue;
    if (!close) stack.push(name);
    else if (stack.pop() !== name) fail(`manifest: unbalanced tag ${name}`);
  }
  if (stack.length > 0) fail('manifest: unclosed tag');
  const id = /<Id>([^<]*)<\/Id>/.exec(xml);
  if (!id || !GUID.test(id[1])) fail('manifest: Id is not a GUID');
  if (!/<bt:String id="Functions\.Namespace" DefaultValue="COMBINATORICS"\s*\/>/.test(xml)) {
    fail('manifest: namespace is not COMBINATORICS');
  }
  const pkg = JSON.parse(readFileSync(join(root, 'package.json'), 'utf8'));
  const version = /<Version>([^<]*)<\/Version>/.exec(xml);
  if (!version || version[1] !== `${pkg.version}.0`) {
    fail(`manifest: Version must be ${pkg.version}.0`);
  }
  const urls = new Set([...xml.matchAll(/DefaultValue="(https:\/\/[^"]*)"/g)].map((m) => m[1]));
  for (const url of urls) {
    if (!url.startsWith(BASE_URL) || !BUILD_FILES.includes(url.slice(BASE_URL.length))) {
      fail(`manifest: resource ${url} is not a file the build writes`);
    }
  }
}

function build(out) {
  if (!out) fail('build needs an output folder');
  checkManifest();
  mkdirSync(out, { recursive: true });
  execFileSync(
    'tsc',
    ['-p', join(root, 'tsconfig.json'), '--noEmit', 'false', '--outDir', out, '--rootDir', repo],
    { stdio: 'inherit' },
  );
  const wrapperDir = join(out, 'wasm', 'js');
  mkdirSync(wrapperDir, { recursive: true });
  copyFileSync(join(repo, 'wasm', 'js', 'index.js'), join(wrapperDir, 'index.js'));
  if (existsSync(WASM_SOURCE)) copyFileSync(WASM_SOURCE, join(wrapperDir, 'combinatorics.wasm'));
  else process.stdout.write('addin: wasm module is not built; skipped\n');
  copyFileSync(join(root, 'src', 'functions.html'), join(out, 'excel', 'src', 'functions.html'));
  functionsJson(false);
  mkdirSync(join(out, 'excel', 'generated'), { recursive: true });
  const json = join(out, 'excel', 'generated', 'functions.json');
  copyFileSync(join(root, 'generated', 'functions.json'), json);
  copyFileSync(join(root, 'manifest.xml'), join(out, 'excel', 'manifest.xml'));
  for (const file of BUILD_FILES) {
    if (!existsSync(join(out, file))) fail(`build output is missing ${file}`);
  }
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const [command, ...rest] = process.argv.slice(2);
  if (command === 'functions-json') functionsJson(rest.includes('--check'));
  else if (command === 'check-manifest') checkManifest(rest[0]);
  else if (command === 'build') build(rest[0]);
  else fail('commands: functions-json [--check], check-manifest [file], build <out>');
}
