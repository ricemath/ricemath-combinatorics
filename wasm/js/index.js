// @ts-check
// ES module of ricemath-combinatorics. It calls the WebAssembly module of this package.
// Each call reserves one buffer in the module, and gives it back in `finally`.

const NAMES = [
  'permutationRank', 'permutationUnrank', 'nextPermutation', 'inverse', 'compose', 'inversions',
  'isEven', 'cycleType', 'order', 'combinationRank', 'combinationUnrank', 'nextCombination',
  'grayEncode', 'grayDecode', 'setPartitionRank', 'setPartitionUnrank', 'nextSetPartition',
  'nextIntegerPartition', 'leastRotation', 'nextNecklace', 'necklaceCount', 'braceletCount',
  'pruferEncode', 'pruferDecode',
];
const ID = Object.fromEntries(NAMES.map((name, i) => [name, i]));
const KINDS = ['invalid_input', 'length', 'overflow', 'internal'];
const MASK = (1n << 64n) - 1n;

/** The error of this package: the kind, the argument name and the reason. */
export class CombinatoricsError extends Error {
  /**
   * @param {'invalid_input' | 'length' | 'overflow' | 'internal'} kind
   * @param {string} argument
   * @param {string} reason
   */
  constructor(kind, argument, reason) {
    super(`${argument}: ${reason}`);
    this.name = 'CombinatoricsError';
    this.kind = kind;
    this.argument = argument;
    this.reason = reason;
  }
}

/**
 * @typedef {object} Exports
 * @property {WebAssembly.Memory} memory
 * @property {(words: number) => number} rmc_reserve
 * @property {(id: number, inLen: number, outLen: number) => number} rmc_call
 * @property {() => number} rmc_error_ptr
 * @property {() => number} rmc_error_len
 * @property {() => void} rmc_release
 */

/** @type {Exports | null} */
let wasm = null;

/** @returns {Exports} */
function api() {
  if (wasm === null) {
    throw new CombinatoricsError('internal', 'module', 'call init() or initSync() first');
  }
  return wasm;
}

/**
 * @param {WebAssembly.Instance} instance
 * @returns {void}
 */
function bind(instance) {
  wasm = /** @type {Exports} */ (/** @type {unknown} */ (instance.exports));
}

/**
 * Loads the module from bytes, so it works in Node. Call it once.
 * @param {BufferSource} bytes
 * @returns {void}
 */
export function initSync(bytes) {
  bind(new WebAssembly.Instance(new WebAssembly.Module(bytes), {}));
}

/**
 * Loads the module. Without an argument it fetches `combinatorics.wasm` next to this file.
 * @param {BufferSource | Response | Promise<Response> | URL | string} [source]
 * @returns {Promise<void>}
 */
export async function init(source) {
  const from = source === undefined ? new URL('combinatorics.wasm', import.meta.url) : source;
  if (from instanceof ArrayBuffer || ArrayBuffer.isView(from)) {
    initSync(from);
    return;
  }
  const response = await (typeof from === 'string' || from instanceof URL ? fetch(from) : from);
  const { instance } = await WebAssembly.instantiateStreaming(response, {}).catch(async () =>
    WebAssembly.instantiate(await response.clone().arrayBuffer(), {}),
  );
  bind(instance);
}

/**
 * @param {string} argument
 * @param {unknown} value
 * @returns {bigint}
 */
function word(argument, value) {
  if (typeof value === 'bigint') {
    if (value < 0n || value > MASK) {
      throw new CombinatoricsError('invalid_input', argument, 'must be in 0..2^64-1');
    }
    return value;
  }
  if (typeof value === 'number' && Number.isSafeInteger(value) && value >= 0) {
    return BigInt(value);
  }
  throw new CombinatoricsError('invalid_input', argument, 'must be a non-negative integer');
}

/**
 * @param {string} argument
 * @param {unknown} list
 * @returns {bigint[]}
 */
function words(argument, list) {
  if (list === null || typeof list !== 'object' || !('length' in list)) {
    throw new CombinatoricsError('invalid_input', argument, 'must be an array of integers');
  }
  const items = /** @type {ArrayLike<unknown>} */ (list);
  return Array.from({ length: items.length }, (_, i) => word(argument, items[i]));
}

/**
 * @typedef {object} Spec
 * @property {number} id
 * @property {bigint[]} input
 * @property {number} outLen
 */

/**
 * Runs one call and gives the output words to `read`. The memory goes back at the end.
 * @template T
 * @param {Spec} spec
 * @param {(out: BigUint64Array) => T} read
 * @returns {T}
 */
function run(spec, read) {
  const m = api();
  try {
    const at = m.rmc_reserve(spec.input.length + spec.outLen);
    new BigUint64Array(m.memory.buffer, at, spec.input.length).set(spec.input);
    const status = m.rmc_call(spec.id, spec.input.length, spec.outLen);
    if (status !== 0) {
      const text = new TextDecoder().decode(
        new Uint8Array(m.memory.buffer, m.rmc_error_ptr(), m.rmc_error_len()),
      );
      const [, argument = '', reason = ''] = text.split('\t');
      const kind = KINDS[status - 1] ?? 'internal';
      throw new CombinatoricsError(/** @type {any} */ (kind), argument, reason);
    }
    const out = new BigUint64Array(m.memory.buffer, at + spec.input.length * 8, spec.outLen);
    return read(out.slice());
  } finally {
    m.rmc_release();
  }
}

/** @param {BigUint64Array} out @param {number} from @param {number} [to] @returns {number[]} */
function list(out, from, to) {
  return Array.from(out.subarray(from, to), Number);
}

/** @param {BigUint64Array} out @param {number} at @returns {bigint} */
function wide(out, at) {
  return (out[at + 1] ?? 0n) * (1n << 64n) + (out[at] ?? 0n);
}

/**
 * @param {number} id
 * @param {bigint[]} input
 * @param {number} outLen
 * @returns {Spec}
 */
function spec(id, input, outLen) {
  return { id, input, outLen };
}

/**
 * @param {string} argument
 * @param {bigint} value
 * @returns {bigint[]}
 */
function rank128(argument, value) {
  const v = typeof value === 'bigint' ? value : 0n;
  if (v < 0n || v >> 128n !== 0n) {
    throw new CombinatoricsError('invalid_input', argument, 'must be in 0..2^128-1');
  }
  return [v & MASK, v >> 64n];
}

/**
 * @param {string} argument
 * @param {number | bigint} value
 * @returns {bigint[]}
 */
function rankArg(argument, value) {
  if (typeof value !== 'bigint' && !(typeof value === 'number' && Number.isSafeInteger(value))) {
    throw new CombinatoricsError('invalid_input', argument, 'must be a non-negative integer');
  }
  return rank128(argument, BigInt(value));
}

/**
 * @param {string} argument
 * @param {number} value
 * @returns {number}
 */
function count(argument, value) {
  if (!Number.isSafeInteger(value) || value < 0 || value > 0xffff) {
    throw new CombinatoricsError('invalid_input', argument, 'must be an integer in 0..65535');
  }
  return value;
}

/** @param {number | bigint} rank @param {number} n @returns {number[]} */
export function permutationUnrank(rank, n) {
  return run(spec(ID.permutationUnrank, rankArg('rank', rank), count('n', n)), (o) => list(o, 0));
}

/** @param {ArrayLike<number>} p @returns {bigint} */
export function permutationRank(p) {
  return run(spec(ID.permutationRank, words('p', p), 2), (o) => wide(o, 0));
}

/** @param {ArrayLike<number>} items @returns {number[] | null} */
export function nextPermutation(items) {
  const input = words('items', items);
  return run(spec(ID.nextPermutation, input, input.length + 1), (o) =>
    o[0] === 1n ? list(o, 1) : null,
  );
}

/** @param {ArrayLike<number>} p @returns {number[]} */
export function inverse(p) {
  const input = words('p', p);
  return run(spec(ID.inverse, input, input.length), (o) => list(o, 0));
}

/** @param {ArrayLike<number>} p @param {ArrayLike<number>} q @returns {number[]} */
export function compose(p, q) {
  const a = words('p', p);
  return run(spec(ID.compose, [BigInt(a.length), ...a, ...words('q', q)], a.length), (o) =>
    list(o, 0),
  );
}

/** @param {ArrayLike<number>} p @returns {bigint} */
export function inversions(p) {
  return run(spec(ID.inversions, words('p', p), 1), (o) => o[0] ?? 0n);
}

/** @param {ArrayLike<number>} p @returns {boolean} */
export function isEven(p) {
  return run(spec(ID.isEven, words('p', p), 1), (o) => o[0] === 1n);
}

/** @param {ArrayLike<number>} p @returns {number[]} */
export function cycleType(p) {
  const input = words('p', p);
  return run(spec(ID.cycleType, input, input.length + 1), (o) => list(o, 1, 1 + Number(o[0])));
}

/** @param {ArrayLike<number>} p @returns {bigint} */
export function order(p) {
  return run(spec(ID.order, words('p', p), 2), (o) => wide(o, 0));
}

/** @param {number} n @param {ArrayLike<number>} items @returns {bigint} */
export function combinationRank(n, items) {
  return run(spec(ID.combinationRank, [word('n', n), ...words('items', items)], 2), (o) =>
    wide(o, 0),
  );
}

/** @param {number} n @param {number | bigint} rank @param {number} k @returns {number[]} */
export function combinationUnrank(n, rank, k) {
  return run(
    spec(ID.combinationUnrank, [word('n', n), ...rankArg('rank', rank)], count('k', k)),
    (o) => list(o, 0),
  );
}

/** @param {number} n @param {ArrayLike<number>} items @returns {number[] | null} */
export function nextCombination(n, items) {
  const input = words('items', items);
  return run(spec(ID.nextCombination, [word('n', n), ...input], input.length + 1), (o) =>
    o[0] === 1n ? list(o, 1) : null,
  );
}

/** @param {number | bigint} value @returns {bigint} */
export function grayEncode(value) {
  return run(spec(ID.grayEncode, [word('value', value)], 1), (o) => o[0] ?? 0n);
}

/** @param {number | bigint} code @returns {bigint} */
export function grayDecode(code) {
  return run(spec(ID.grayDecode, [word('code', code)], 1), (o) => o[0] ?? 0n);
}

/** @param {ArrayLike<number>} growth @returns {bigint} */
export function setPartitionRank(growth) {
  return run(spec(ID.setPartitionRank, words('growth', growth), 2), (o) => wide(o, 0));
}

/** @param {number | bigint} rank @param {number} n @returns {number[]} */
export function setPartitionUnrank(rank, n) {
  return run(spec(ID.setPartitionUnrank, rankArg('rank', rank), count('n', n)), (o) =>
    list(o, 0),
  );
}

/** @param {ArrayLike<number>} growth @returns {number[] | null} */
export function nextSetPartition(growth) {
  const input = words('growth', growth);
  return run(spec(ID.nextSetPartition, input, input.length + 1), (o) =>
    o[0] === 1n ? list(o, 1) : null,
  );
}

/**
 * The next integer partition, or null after the last one. The buffer has room for the sum.
 * @param {ArrayLike<number>} parts
 * @returns {number[] | null}
 */
export function nextIntegerPartition(parts) {
  const input = words('parts', parts);
  const total = input.reduce((a, b) => a + b, 0n);
  if (total > 0xffffn) {
    throw new CombinatoricsError('invalid_input', 'parts', 'the sum must be at most 65535');
  }
  const room = Number(total);
  const padded = [...input, ...Array.from({ length: Math.max(0, room - input.length) }, () => 0n)];
  return run(spec(ID.nextIntegerPartition, [BigInt(input.length), ...padded], padded.length + 2), (o) =>
    o[0] === 1n ? list(o, 2, 2 + Number(o[1])) : null,
  );
}

/** @param {ArrayLike<number>} items @returns {number} */
export function leastRotation(items) {
  return run(spec(ID.leastRotation, words('items', items), 1), (o) => Number(o[0]));
}

/** @param {number} k @param {ArrayLike<number>} items @returns {number[] | null} */
export function nextNecklace(k, items) {
  const input = words('items', items);
  return run(spec(ID.nextNecklace, [word('k', k), ...input], input.length + 1), (o) =>
    o[0] === 1n ? list(o, 1) : null,
  );
}

/** @param {number} n @param {number} k @returns {bigint} */
export function necklaceCount(n, k) {
  return run(spec(ID.necklaceCount, [word('n', n), word('k', k)], 2), (o) => wide(o, 0));
}

/** @param {number} n @param {number} k @returns {bigint} */
export function braceletCount(n, k) {
  return run(spec(ID.braceletCount, [word('n', n), word('k', k)], 2), (o) => wide(o, 0));
}

/** @param {number} n @param {ArrayLike<number>} edges flat list: u0, v0, u1, v1, ... @returns {number[]} */
export function pruferEncode(n, edges) {
  const input = words('edges', edges);
  const outLen = Math.max(0, Math.min(Number(word('n', n)) - 2, input.length));
  return run(spec(ID.pruferEncode, [word('n', n), ...input], outLen), (o) => list(o, 0));
}

/** @param {ArrayLike<number>} code @returns {number[]} flat list of edges */
export function pruferDecode(code) {
  const input = words('code', code);
  return run(spec(ID.pruferDecode, input, 2 * (input.length + 1)), (o) => list(o, 0));
}
