# Methods: partition

A set partition of `n` items is a restricted growth string: the first item is 0 and each item is at most 1 above the largest item before it.
The length is at most 25.

The count table `C(r, b)` is the number of ways to finish a string when `r` items remain and `b` blocks are used. It is built by
`C(0, b) = 1` and `C(r, b) = b * C(r - 1, b) + C(r - 1, b + 1)` (reuse one of `b` blocks, or open a new one). All entries needed for `n <= 25` fit in `u128`.

## set_partition_rank

**What it calculates.** The place of `growth` among all strings of its length, counted from 0.

**Equation.** `rank = sum over i of growth[i] * C(n - i - 1, b_i)`, where `b_i` is the number of blocks used before place `i` (the largest earlier item plus 1).

**Steps.** `InvalidInput` for `growth` if it is not valid or longer than 25. Build the table. For each place add the term, then update `b`.

**Source.** The cited pages were not read; no derivation yet. Gap list.

## set_partition_unrank

**What it calculates.** The string of length `out.len()` at place `rank`.

**Steps.** `InvalidInput` for `out` if it is longer than 25, and for `rank` if `rank >= C(n, 0)` (the Bell number of `n`). For each place `i` let `block = C(n - i - 1, b)`. Start with `value = 0` and, while `value < b` and `rest >= block`, subtract `block` and add 1 to `value`. Write `value` and update `b`. On an error `out` does not change.

**Source.** Not read; no derivation yet. Gap list.

## next_set_partition

**What it calculates.** The next string in lexicographic order.

**Steps.** If `growth` is not valid, return `false` and change nothing. Scan once; keep the last place `i` whose item is below the number of blocks used before it. If there is none, fill with 0 and return `false`. Else add 1 to item `i`, set all later items to 0 and return `true`.

**Range and errors.** No error value. The empty string gives `false`.

**Source.** The cited page was not read; no derivation yet. Gap list.

## next_integer_partition

**What it calculates.** The next partition of the same sum, in descending lexicographic order, from `[n]` to all ones.

**Steps.** `parts[..len]` must be positive and not rising: `Length` for `parts` if `len` is above the buffer, `InvalidInput` for `parts` otherwise. Find the last part above 1 (the pivot). If none (all ones, or `len = 0`), return `Ok(None)` and change nothing. Let `value = parts[pivot] - 1` and `rest = len - pivot` (the unit taken from the pivot and the trailing ones). Write `rest / value` parts of `value` from the pivot, then one part `rest mod value` if it is not 0. Return the new length. `Length` for `parts` if that length is above the buffer.

**Source.** The cited page was not read; no derivation yet. Gap list.
