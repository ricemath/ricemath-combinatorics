# Methods: necklace

A necklace over `0..k` is a word that is the least of its rotations.

## least_rotation

**What it calculates.** The smallest start of the lexicographically least rotation of `items`.

**Steps.** Two candidate starts `i = 0` and `j = 1` and an `offset = 0`. While `i`, `j` and `offset` are below `n`: compare the items at `i + offset` and `j + offset` (indices taken mod `n`). Equal: add 1 to `offset`. If the item at `i` side is larger, move `i` to `i + offset + 1` (and to `j + 1` if that is not above `j`) and set `offset = 0`. If it is smaller, do the same for `j`. Return `min(i, j)`. Runs in O(n) comparisons with constant space.

**Range and errors.** None; any slice of `Ord` items is valid. The empty slice gives 0.

**Source.** Booth 1980 and the cited page were not read. The code is a two-pointer scan; whether it is the algorithm of that paper is not known. Gap list.

## next_necklace

**What it calculates.** The next necklace of the same length over `0..k` in lexicographic order.

**Steps.** `InvalidInput` for `k = 0`, for an item `>= k`, or for `items` that is not its own least rotation (`least_rotation(items) != 0`). Then loop: find the rightmost item below `k - 1`. If none, fill `items` with 0 and return `Ok(false)`. Add 1 to that item at index `index`; set `period = index + 1`; copy `items[j mod period]` into each place `j >= period`. If `period` divides the length, return `Ok(true)`; else repeat the loop.

**Range and errors.** `InvalidInput` for `k` or `items`; an error leaves `items` unchanged. The empty slice gives `Ok(false)`.

**Source.** The spec names Fredricksen, Kessler and Maiorana; nobody read them. No derivation yet. Gap list.

## necklace_count

**What it calculates.** The number of necklaces of length `n` over `k` symbols.

**Equation.** `N(n, k) = (1/n) * sum over d dividing n of phi(d) * k^(n/d)`.

**Steps.** `InvalidInput` for `k = 0`. Return 1 for `n = 0` or `k = 1`. Return `Overflow` for `n >= 256` (then `2^n / (2n)` is above `u128::MAX`). Else add the terms `phi(d) * k^(n/d)` for each divisor `d`, each stored as a quotient and a remainder of the divisor `n`, so that a numerator above `u128` is allowed when the count fits. `phi` is found by trial division up to the square root. `Overflow` if a sum does not fit.

**Source.** The cited pages were not read. The formula is not derived here. Gap list.

## bracelet_count

**What it calculates.** The number of bracelets of length `n` over `k` symbols (rotations and reflections are one).

**Equation.** `B(n, k) = (1/(2n)) * (sum over d dividing n of phi(d) * k^(n/d) + R)`. For odd `n`, `R = n * k^((n+1)/2)`. For even `n`, `R = (n/2) * k^(n/2 + 1) + (n/2) * k^(n/2)`.

**Steps.** As [necklace_count](#necklace_count), with the divisor `2n` and the terms `R` added.

**Range and errors.** As necklace_count. `n = 0` or `k = 1` gives 1.

**Source.** The cited page was not read. The reflection terms are written from the code, not derived. Gap list.
