import { createRequire } from 'node:module';
import { homedir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const tools = process.env.RICEMATH_JS_TOOLS ?? join(homedir(), '.local/share/ricemath-js-tools');
const require = createRequire(join(tools, 'node_modules', 'x.js'));
const tseslint = require('typescript-eslint');
const ts = require('typescript');

const root = fileURLToPath(new URL('.', import.meta.url));
const files = [
  'src/engine.ts',
  'src/functions.ts',
  'src/register.ts',
  'tests/addin.test.ts',
  'tests/dispatch.test.ts',
  'tests/replay.test.ts',
  'tests/lib/fixtures.ts',
  'tests/docs.test.ts',
  'examples/example.ts',
].map((name) => join(root, name));
// One program over the sources and the tests: test types come from the host @types/node.
const program = ts.createProgram(files, {
  strict: true,
  noEmit: true,
  skipLibCheck: true,
  allowImportingTsExtensions: true,
  verbatimModuleSyntax: true,
  noUncheckedIndexedAccess: true,
  target: ts.ScriptTarget.ES2022,
  module: ts.ModuleKind.ESNext,
  moduleResolution: ts.ModuleResolutionKind.Bundler,
  types: ['node'],
  typeRoots: [join(tools, 'node_modules', '@types')],
});

export default tseslint.config(
  ...tseslint.configs.strictTypeChecked,
  ...tseslint.configs.stylisticTypeChecked,
  {
    files: ['**/*.ts'],
    languageOptions: { parserOptions: { programs: [program] } },
    rules: {
      'no-warning-comments': ['error', { terms: ['todo', 'fixme', 'xxx'], location: 'anywhere' }],
      '@typescript-eslint/explicit-function-return-type': 'error',
      'max-lines-per-function': ['error', 80],
      complexity: ['error', 20],
    },
  },
);
