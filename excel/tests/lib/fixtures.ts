import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

/** One row of `tests/fixtures/values.tsv`. */
export interface FixtureRow {
  readonly function: string;
  readonly args: readonly string[];
  readonly error: string;
  readonly value: string;
  readonly scale: string;
}

/** Reads the fixture file: `#` lines and the header are skipped, fields are split at tabs. */
export function readFixtures(): FixtureRow[] {
  const path = fileURLToPath(new URL('../../../tests/fixtures/values.tsv', import.meta.url));
  const rows: FixtureRow[] = [];
  let header = true;
  for (const line of readFileSync(path, 'utf8').split('\n')) {
    if (line === '' || line.startsWith('#')) {
      continue;
    }
    if (header) {
      header = false;
      continue;
    }
    const [name = '', args = '', error = '', value = '', scale = ''] = line.split('\t');
    rows.push({ function: name, args: args.split(';'), error, value, scale });
  }
  return rows;
}

/** A list with commas as a one-row range; an empty list is an empty row. */
export function range(text: string): number[][] {
  return [
    text
      .split(',')
      .filter((t) => t !== '')
      .map(Number),
  ];
}

/** A list with commas as numbers. */
export function list(text: string): number[] {
  return text
    .split(',')
    .filter((t) => t !== '')
    .map(Number);
}

/** A whole number as the custom functions return it: a number, or digit text above 2^53. */
export function whole(text: string): number | string {
  return BigInt(text) <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(text) : text;
}
