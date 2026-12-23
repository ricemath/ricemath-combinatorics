import type * as Wrapper from '../../wasm/js/index.js';

/** The `f64` side of the wasm wrapper: numbers are doubles. */
export type F64 = typeof Wrapper;

/** The loaded engine. */
export interface Engine {
  readonly f64: F64;
}

/** The Excel error codes that a custom function returns. */
export type ExcelErrorCode = '#NUM!' | '#N/A' | '#VALUE!';

type ErrorFactory = (code: ExcelErrorCode, message: string) => Error;

let current: Engine | null = null;

function defaultFactory(code: ExcelErrorCode, message: string): Error {
  const error = new Error(`${code} ${message}`);
  error.name = code;
  return error;
}

let factory: ErrorFactory = defaultFactory;

/** Sets the engine. Call it once after the wasm module is loaded. */
export function setEngine(engineValue: Engine): void {
  current = engineValue;
}

/** Returns the engine. It throws before `setEngine`. */
export function engine(): Engine {
  if (current === null) {
    throw new Error('engine is not set: call setEngine first');
  }
  return current;
}

/** Sets the function that makes an Excel error (the host passes `CustomFunctions.Error`). */
export function setErrorFactory(value: ErrorFactory): void {
  factory = value;
}

/** Makes an Excel error with the factory. */
export function excelError(code: ExcelErrorCode, message: string): Error {
  return factory(code, message);
}

interface WrapperError {
  readonly kind: string;
  readonly argument: string;
  readonly reason: string;
}

function isWrapperError(value: unknown): value is Error & WrapperError {
  return (
    value instanceof Error &&
    value.name === 'CombinatoricsError' &&
    'kind' in value &&
    'argument' in value &&
    'reason' in value
  );
}

/**
 * Runs `fn` and maps a `CombinatoricsError`: invalid input to `#NUM!` (the message names the
 * input), other kinds to `#VALUE!`. Other exceptions pass.
 */
export function call<T>(fn: () => T): T {
  try {
    return fn();
  } catch (error) {
    if (isWrapperError(error)) {
      const code: ExcelErrorCode = error.kind === 'invalid_input' ? '#NUM!' : '#VALUE!';
      throw excelError(code, `${error.argument}: ${error.reason}`);
    }
    throw error;
  }
}
