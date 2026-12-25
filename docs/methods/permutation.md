# Methods: permutation

## rank

**What it calculates.** The place of a permutation of `0..n` in lexicographic order, counted from 0. `n` is at most 34 (`MAX_LEN`), because `34!` is below `2^128`.

**Equation.** `rank = (...((d_0 * (n - 1) + d_1) * (n - 2) + d_2) ...) * 1 + d_(n-1)`, where `d_i` is the number of unused values below `permutation[i]`.

**Steps.** `InvalidInput` for `permutation` if `n > 34`, a value is `>= n`, or a value repeats. Keep a bit mask of used values. At place `i` count the unused values below the item, set `result = result * (n - i) + count`, then mark the item used.

**Source.** The cited pages were not read; no derivation yet. Gap list.

## unrank

**What it calculates.** The permutation of `0..out.len()` at place `rank`.

**Steps.** `InvalidInput` for `out` if it has more than 34 items, and for `rank` if `rank >= n!`. Let `block = n!`. At place `i`: `block = block / (n - i)`, `skip = rest / block`, `rest = rest mod block`; write the `skip`-th unused value in ascending order and mark it used. On an error `out` does not change.

**Source.** The cited page was not read; no derivation yet. Gap list.

## next_permutation

**What it calculates.** The next arrangement of `items` in lexicographic order; equal items are allowed and each different arrangement comes one time.

**Steps.** Find the rightmost place `i` with `items[i] < items[i + 1]`. If there is none, reverse `items` (it is then sorted) and return `false`. Else swap `items[i]` with the rightmost later item that is larger, reverse the items after `i`, and return `true`.

**Range and errors.** No error value. Any slice of `Ord` items is valid.

**Source.** The cited section was not read; no derivation yet. Gap list.
