import { call, engine, excelError } from './engine.ts';

const MAX_ITEM = 0xffff_ffff;

/** Reads a range row by row as a list of whole numbers; throws `#NUM!` naming the input. */
function intList(name: string, range: number[][]): number[] {
  const items: number[] = [];
  for (const row of range) {
    for (const cell of row) {
      if (!Number.isInteger(cell) || cell < 0 || cell > MAX_ITEM) {
        throw excelError('#NUM!', `${name}: whole numbers 0 to${String(MAX_ITEM)}`);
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

/** A small whole number argument (a size, a count or a base); throws `#NUM!` naming the input. */
function small(name: string, value: number): number {
  if (!Number.isInteger(value) || value < 0 || value > MAX_ITEM) {
    throw excelError('#NUM!', `${name}: whole number 0 to ${String(MAX_ITEM)}`);
  }
  return value;
}

/** A big whole number argument: a number up to 2^53 or digit text. */
function big(name: string, value: number | string): number | bigint {
  if (typeof value === 'string') {
    if (!/^\d{1,40}$/.test(value)) {
      throw excelError('#NUM!', `${name}: digit text`);
    }
    return BigInt(value);
  }
  if (!Number.isInteger(value) || value < 0 || value > Number.MAX_SAFE_INTEGER) {
    throw excelError('#NUM!', `${name}: whole number 0 to 2^53, or digit text`);
  }
  return value;
}

/** A successor list as a column; no successor is `#N/A`. */
function successor(items: number[] | null): number[][] {
  if (items === null) {
    throw excelError('#N/A', 'no next item: this is the last one');
  }
  return column(items);
}

/**
 * Returns the cycle lengths of a permutation, in the order of the library.
 * @customfunction CYCLE_TYPE
 * @param p The permutation: a range of whole numbers from 0 to n-1, each once, row by row.
 * @returns The cycle lengths as a column.
 */
export function cycleType(p: number[][]): number[][] {
  return call(() => column(engine().f64.cycleType(intList('p', p))));
}

/**
 * Returns the order of a permutation: the least m above 0 with p^m equal to the identity.
 * @customfunction ORDER
 * @param p The permutation: a range of whole numbers from 0 to n-1, each once, row by row.
 * @returns The order, as digit text above 2^53.
 */
export function order(p: number[][]): number | string {
  return call(() => count(engine().f64.order(intList('p', p))));
}

/**
 * Returns the rank of a k-subset of 0 to n-1 in lexicographic order.
 * @customfunction COMBINATION_RANK
 * @param n The size of the base set: a whole number.
 * @param items The subset: a range of increasing whole numbers below n, row by row.
 * @returns The rank from 0, as digit text above 2^53.
 */
export function combinationRank(n: number, items: number[][]): number | string {
  return call(() => count(engine().f64.combinationRank(small('n', n), intList('items', items))));
}

/**
 * Returns the k-subset of 0 to n-1 with a given rank.
 * @customfunction COMBINATION_UNRANK
 * @param n The size of the base set: a whole number.
 * @param rank The rank from 0: a whole number up to 2^53, or digit text.
 * @param out The size k of the subset: a whole number.
 * @returns The subset as a column.
 */
export function combinationUnrank(n: number, rank: number | string, out: number): number[][] {
  return call(() =>
    column(engine().f64.combinationUnrank(small('n', n), big('rank', rank), small('out', out))),
  );
}

/**
 * Returns the next k-subset of 0 to n-1 in lexicographic order.
 * @customfunction NEXT_COMBINATION
 * @param n The size of the base set: a whole number.
 * @param items The subset: a range of increasing whole numbers below n, row by row.
 * @returns The next subset as a column, or #N/A for the last one.
 */
export function nextCombination(n: number, items: number[][]): number[][] {
  return call(() =>
    successor(engine().f64.nextCombination(small('n', n), intList('items', items))),
  );
}

/**
 * Returns the binary reflected Gray code of a number.
 * @customfunction GRAY_ENCODE
 * @param value The number: a whole number from 0 to 2^64-1, as digit text above 2^53.
 * @returns The Gray code, as digit text above 2^53.
 */
export function grayEncode(value: number | string): number | string {
  return call(() => count(engine().f64.grayEncode(big('value', value))));
}

/**
 * Returns the number that has a given binary reflected Gray code.
 * @customfunction GRAY_DECODE
 * @param code The Gray code: a whole number from 0 to 2^64-1, as digit text above 2^53.
 * @returns The number, as digit text above 2^53.
 */
export function grayDecode(code: number | string): number | string {
  return call(() => count(engine().f64.grayDecode(big('code', code))));
}

/**
 * Returns the position of the least rotation of a list.
 * @customfunction LEAST_ROTATION
 * @param items The list: a range of whole numbers, row by row.
 * @returns The start index from 0 of the least rotation.
 */
export function leastRotation(items: number[][]): number {
  return call(() => engine().f64.leastRotation(intList('items', items)));
}

/**
 * Returns the next necklace of the same length over k symbols in lexicographic order.
 * @customfunction NEXT_NECKLACE
 * @param k The number of symbols: a whole number.
 * @param items The necklace: a range of whole numbers below k, row by row.
 * @returns The next necklace as a column, or #N/A for the last one.
 */
export function nextNecklace(k: number, items: number[][]): number[][] {
  return call(() => successor(engine().f64.nextNecklace(small('k', k), intList('items', items))));
}

/**
 * Counts the necklaces of n beads with k colours (rotations are equal).
 * @customfunction NECKLACE_COUNT
 * @param n The number of beads: a whole number.
 * @param k The number of colours: a whole number.
 * @returns The count, as digit text above 2^53.
 */
export function necklaceCount(n: number, k: number): number | string {
  return call(() => count(engine().f64.necklaceCount(small('n', n), small('k', k))));
}

/**
 * Counts the bracelets of n beads with k colours (rotations and reflections are equal).
 * @customfunction BRACELET_COUNT
 * @param n The number of beads: a whole number.
 * @param k The number of colours: a whole number.
 * @returns The count, as digit text above 2^53.
 */
export function braceletCount(n: number, k: number): number | string {
  return call(() => count(engine().f64.braceletCount(small('n', n), small('k', k))));
}

/**
 * Returns the rank of a set partition given as a restricted growth string.
 * @customfunction SET_PARTITION_RANK
 * @param growth The growth string: a range of whole numbers, row by row.
 * @returns The rank from 0, as digit text above 2^53.
 */
export function setPartitionRank(growth: number[][]): number | string {
  return call(() => count(engine().f64.setPartitionRank(intList('growth', growth))));
}

/**
 * Returns the set partition of n items with a given rank.
 * @customfunction SET_PARTITION_UNRANK
 * @param rank The rank from 0: a whole number up to 2^53, or digit text.
 * @param out The number n of items: a whole number.
 * @returns The restricted growth string as a column.
 */
export function setPartitionUnrank(rank: number | string, out: number): number[][] {
  return call(() => column(engine().f64.setPartitionUnrank(big('rank', rank), small('out', out))));
}

/**
 * Returns the next set partition as a restricted growth string.
 * @customfunction NEXT_SET_PARTITION
 * @param growth The growth string: a range of whole numbers, row by row.
 * @returns The next growth string as a column, or #N/A for the last one.
 */
export function nextSetPartition(growth: number[][]): number[][] {
  return call(() => successor(engine().f64.nextSetPartition(intList('growth', growth))));
}

/**
 * Returns the next integer partition in reverse lexicographic order.
 * @customfunction NEXT_INTEGER_PARTITION
 * @param parts The parts: a range of whole numbers in falling order, row by row.
 * @param len The number of parts to use from the range; empty for all of them.
 * @returns The next partition as a column, or #N/A for the last one.
 */
export function nextIntegerPartition(parts: number[][], len?: number): number[][] {
  return call(() => {
    const items = intList('parts', parts);
    const used = len === undefined ? items : items.slice(0, small('len', len));
    return successor(engine().f64.nextIntegerPartition(used));
  });
}

/**
 * Returns the rank of a permutation in lexicographic order.
 * @customfunction RANK
 * @param permutation The permutation: a range of whole numbers from 0 to n-1, each once.
 * @returns The rank from 0, as digit text above 2^53.
 */
export function rank(permutation: number[][]): number | string {
  return call(() => count(engine().f64.permutationRank(intList('permutation', permutation))));
}

/**
 * Returns the permutation of n items with a given rank.
 * @customfunction UNRANK
 * @param rank The rank from 0: a whole number up to 2^53, or digit text.
 * @param out The number n of items: a whole number.
 * @returns The permutation as a column.
 */
export function unrank(rank: number | string, out: number): number[][] {
  return call(() => column(engine().f64.permutationUnrank(big('rank', rank), small('out', out))));
}

/**
 * Returns the next permutation in lexicographic order.
 * @customfunction NEXT_PERMUTATION
 * @param items The items: a range of whole numbers, row by row.
 * @returns The next arrangement as a column, or #N/A for the last one.
 */
export function nextPermutation(items: number[][]): number[][] {
  return call(() => successor(engine().f64.nextPermutation(intList('items', items))));
}

/**
 * Returns the Pruefer code of a labelled tree.
 * @customfunction PRUFER_ENCODE
 * @param n The number of nodes: a whole number from 2.
 * @param edges The n-1 edges: a range of node pairs from 0 to n-1, row by row.
 * @returns The code of n-2 nodes as a column.
 */
export function pruferEncode(n: number, edges: number[][]): number[][] {
  return call(() => column(engine().f64.pruferEncode(small('n', n), intList('edges', edges))));
}

/**
 * Returns the edges of the labelled tree that has a Pruefer code.
 * @customfunction PRUFER_DECODE
 * @param code The code: a range of whole numbers from 0 to n-1, row by row.
 * @returns The n-1 edges as rows of two nodes.
 */
export function pruferDecode(code: number[][]): number[][] {
  return call(() => {
    const flat = engine().f64.pruferDecode(intList('code', code));
    const rows: number[][] = [];
    for (let i = 0; i + 1 < flat.length; i += 2) {
      rows.push([flat[i] ?? 0, flat[i + 1] ?? 0]);
    }
    return rows;
  });
}
