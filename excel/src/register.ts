import * as wrapper from '../../wasm/js/index.js';
import { setEngine, setErrorFactory } from './engine.ts';
import type { ExcelErrorCode } from './engine.ts';
import * as fn from './functions.ts';

// The few host declarations that this file needs. There is no typings package.
type HostErrorCode = 'invalidNumber' | 'notAvailable' | 'invalidValue';
declare const Office: { onReady: (callback: () => void) => Promise<unknown> };
declare const CustomFunctions: {
  associate: (id: string, fn: (...args: never[]) => unknown) => void;
  Error: new (code: HostErrorCode, message?: string) => Error;
};

const HOST_CODE: Record<ExcelErrorCode, HostErrorCode> = {
  '#NUM!': 'invalidNumber',
  '#N/A': 'notAvailable',
  '#VALUE!': 'invalidValue',
};

/** Every custom function by its id: the same ids as `generated/functions.json`. */
const FUNCTIONS: Record<string, (...args: never[]) => unknown> = {
  INVERSE: fn.inverse,
  COMPOSE: fn.compose,
  INVERSIONS: fn.inversions,
  IS_EVEN: fn.isEven,
  CYCLE_TYPE: fn.cycleType,
  ORDER: fn.order,
  COMBINATION_RANK: fn.combinationRank,
  COMBINATION_UNRANK: fn.combinationUnrank,
  NEXT_COMBINATION: fn.nextCombination,
  GRAY_ENCODE: fn.grayEncode,
  GRAY_DECODE: fn.grayDecode,
  LEAST_ROTATION: fn.leastRotation,
  NEXT_NECKLACE: fn.nextNecklace,
  NECKLACE_COUNT: fn.necklaceCount,
  BRACELET_COUNT: fn.braceletCount,
  SET_PARTITION_RANK: fn.setPartitionRank,
  SET_PARTITION_UNRANK: fn.setPartitionUnrank,
  NEXT_SET_PARTITION: fn.nextSetPartition,
  NEXT_INTEGER_PARTITION: fn.nextIntegerPartition,
  RANK: fn.rank,
  UNRANK: fn.unrank,
  NEXT_PERMUTATION: fn.nextPermutation,
  PRUFER_ENCODE: fn.pruferEncode,
  PRUFER_DECODE: fn.pruferDecode,
};

async function start(): Promise<void> {
  // The module sits next to the wrapper, as in the repository.
  await wrapper.init(new URL('../../wasm/js/combinatorics.wasm', import.meta.url));
  setEngine({ f64: wrapper });
  setErrorFactory((code, message) => new CustomFunctions.Error(HOST_CODE[code], message));
  for (const [id, implementation] of Object.entries(FUNCTIONS)) {
    CustomFunctions.associate(id, implementation);
  }
}

void Office.onReady(() => {
  void start();
});
