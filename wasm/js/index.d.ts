/** The kind of a `CombinatoricsError`. */
export type ErrorKind = 'invalid_input' | 'length' | 'overflow' | 'internal';

/** A list of non-negative integers: an array or a typed array. */
export type IntList = ArrayLike<number>;

/** An integer that can be above 2^53: a number or a bigint. */
export type Int = number | bigint;

/** The error of this package. */
export declare class CombinatoricsError extends Error {
  constructor(kind: ErrorKind, argument: string, reason: string);
  /** The kind of the error. */
  readonly kind: ErrorKind;
  /** The name of the argument that Rust rejects. */
  readonly argument: string;
  /** The reason in plain words. */
  readonly reason: string;
}

/** Loads the module from bytes (Node). Call it once. */
export declare function initSync(bytes: BufferSource): void;
/** Loads the module. Without an argument it fetches `combinatorics.wasm` next to this file. */
export declare function init(
  source?: BufferSource | Response | Promise<Response> | URL | string,
): Promise<void>;

export declare function permutationRank(p: IntList): bigint;
export declare function permutationUnrank(rank: Int, n: number): number[];
export declare function nextPermutation(items: IntList): number[] | null;
export declare function inverse(p: IntList): number[];
export declare function compose(p: IntList, q: IntList): number[];
export declare function inversions(p: IntList): bigint;
export declare function isEven(p: IntList): boolean;
export declare function cycleType(p: IntList): number[];
export declare function order(p: IntList): bigint;
export declare function combinationRank(n: number, items: IntList): bigint;
export declare function combinationUnrank(n: number, rank: Int, k: number): number[];
export declare function nextCombination(n: number, items: IntList): number[] | null;
export declare function grayEncode(value: Int): bigint;
export declare function grayDecode(code: Int): bigint;
export declare function setPartitionRank(growth: IntList): bigint;
export declare function setPartitionUnrank(rank: Int, n: number): number[];
export declare function nextSetPartition(growth: IntList): number[] | null;
export declare function nextIntegerPartition(parts: IntList): number[] | null;
export declare function leastRotation(items: IntList): number;
export declare function nextNecklace(k: number, items: IntList): number[] | null;
export declare function necklaceCount(n: number, k: number): bigint;
export declare function braceletCount(n: number, k: number): bigint;
export declare function pruferEncode(n: number, edges: IntList): number[];
export declare function pruferDecode(code: IntList): number[];
