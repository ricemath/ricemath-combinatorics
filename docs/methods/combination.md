# Methods: combination

A subset of `0..n` with `k` items is a slice `items` that rises strictly with each item below `n`. The order is lexicographic.
The number `C(n, k)` is found by the product `C = ((n-k+1)/1) * ((n-k+2)/2) * ... * ((n)/k)` with `k` replaced by `min(k, n-k)`;
each step cancels the greatest common divisor of the numerator and divisor first.
The remaining divisor is coprime to the numerator. Since the step is an integer, this divisor divides the previous result exactly.
Divide the previous result, then use a checked multiply by the reduced numerator.
The partial binomial numbers do not decrease, so `Overflow` means the final number does not fit in `u128`.

## combination_rank

**What it calculates.** The place of `items` among all subsets of the same size, counted from 0.

**Equation.** `rank = C(n, k) - 1 - sum over i of C(n - 1 - c_i, k - i)`, with `c_i = items[i]`.

**Steps.** Check the items (`InvalidInput` for `items`). Compute `C(n, k)`. Add `C(n - 1 - c_i, k - i)` for each `i`. Return the total minus 1 minus the sum.

**Range and errors.** `InvalidInput` for `items`; `Overflow` if a binomial number does not fit in `u128`. Example: `n = 4`, `[2, 3]` gives 5.

**Source.** The pages named in the register were not read. The equation is written from the code. No derivation yet, so the function is in the gap list.

## combination_unrank

**What it calculates.** The subset with `out.len()` items at place `rank`.

**Equation.** The subsets whose item `i` equals `v`, after the earlier items are fixed, number `C(n - 1 - v, k - 1 - i)`.

**Steps.** `k = out.len()`; `InvalidInput` for `out` if `k > n`. `Overflow` if `C(n, k)` does not fit; `InvalidInput` for `rank` if `rank >= C(n, k)`. Then, for each slot, start at the value after the earlier item and, while `rest >= block`, subtract the block `C(n - 1 - value, k - 1 - i)` and add 1 to `value`. Write `value`.

**Range and errors.** As above. On an error `out` does not change.

**Source.** Not read; no derivation yet. Gap list.

## next_combination

**What it calculates.** The next subset of the same size in lexicographic order.

**Steps.** If `items` is not a valid subset, return `false` and change nothing. Find the rightmost `i` with `items[i] < n - k + i`. If there is none, set `items` to `0, 1, ..., k-1` and return `false`. Else set `items[i], items[i+1], ...` to `items[i] + 1`, `items[i] + 2`, ... and return `true`.

**Range and errors.** No error value: an invalid subset gives `false`. The empty subset gives `false`.

**Source.** Not read; no derivation yet. Gap list.
