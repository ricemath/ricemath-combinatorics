import { call, engine, excelError } from './engine.ts';

const MAX_ITEM = 0xffff_ffff;

/** Reads a range row by row as a list of whole numbers; throws `#NUM!` naming the input. */
function intList(name: string, range: number[][]): number[] {
  const items: number[] = [];
  for (const row of range) {
    for (const cell of row) {
      if (!Number.isInteger(cell) || cell < 0 || cell > MAX_ITEM) {
        throw excelError('#NUM!', `${name}: each item must be a whole number from 0 to ${String(MAX_ITEM)}`);
      }
      items.push(cell);
    }
  }
  return items;
}

/** A list as a column. */
function column(items: readonly number[]): number[][] {
  return items.map((item) => [item]);
}

/** A count as a number, or as digit text above 2^53. */
function count(value: bigint): number | string {
  return value <= BigInt(Number.MAX_SAFE_INTEGER) ? Number(value) : value.toString();
}

/**
 * Returns the inverse of a permutation of 0 to n-1.
 * @customfunction INVERSE
 * @param p The permutation: a range of whole numbers from 0 to n-1, each once, row by row.
 * @returns The inverse permutation as a column.
 */
export function inverse(p: number[][]): number[][] {
  return call(() => column(engine().f64.inverse(intList('p', p))));
}

/**
 * Returns the composition of two permutations of the same length: item i is p[q[i]].
 * @customfunction COMPOSE
 * @param p The first permutation: a range of whole numbers from 0 to n-1, row by row.
 * @param q The second permutation: a range of the same length, row by row.
 * @returns The composed permutation as a column.
 */
export function compose(p: number[][], q: number[][]): number[][] {
  return call(() => column(engine().f64.compose(intList('p', p), intList('q', q))));
}

/**
 * Counts the inversions of a permutation: the pairs i < j with p[i] > p[j].
 * @customfunction INVERSIONS
 * @param p The permutation: a range of whole numbers from 0 to n-1, each once, row by row.
 * @returns The number of inversions, as digit text above 2^53.
 */
export function inversions(p: number[][]): number | string {
  return call(() => count(engine().f64.inversions(intList('p', p))));
}

/**
 * Tests whether a permutation is even.
 * @customfunction IS_EVEN
 * @param p The permutation: a range of whole numbers from 0 to n-1, each once, row by row.
 * @returns TRUE for an even permutation, FALSE for an odd one.
 */
export function isEven(p: number[][]): boolean {
  return call(() => engine().f64.isEven(intList('p', p)));
}
