# Methods: arithmetic

Each section says what the function calculates, the equation, the steps of the code, the range and errors, and the source.
A permutation `p` of length `n` is a slice that holds each of `0..n` one time. Every function here checks this first
(a slice with a value of `n` or more, or a repeated value, gives `InvalidInput` for `p`). The check compares each item with the earlier items: O(n²) steps.

## inverse

**What it calculates.** The permutation `q` that undoes `p`.

**Equation.** `q[p[i]] = i` for each `i` in `0..n`.

**Steps.** Check `p` and the length of `out` (at least `n`). Then, for each `i`, write `i` into `out[p[i]]`. Items of `out` at `n` or more do not change. On an error `out` does not change.

**Range and errors.** `InvalidInput` for `p`; `Length` for `out`. The empty permutation is valid.

**Definition.** The inverse of a bijection `p` on `0..n` is the map `q` with `q(p(i)) = i`. Because `p` is a bijection, each place `p[i]` is written exactly one time, so `q` is a permutation and `p(q(j)) = j` too.

## compose

**What it calculates.** The product of two permutations of the same length.

**Equation.** `out[i] = p[q[i]]`: apply `q`, then `p`.

**Steps.** Check `p`. Check that `q` has the length of `p` (`Length` for `q`). Check `q`. Check the length of `out`. Then, for each `i`, write `p[q[i]]` into `out[i]`.

**Range and errors.** `InvalidInput` for `p` or `q`; `Length` for `q` or `out`. Empty inputs are valid. On an error `out` does not change.

**Definition.** The product `p∘q` of two maps is `(p∘q)(i) = p(q(i))`. The code writes exactly this value for each `i`.

## inversions

**What it calculates.** The number of pairs of places that are in the wrong order.

**Equation.** `inv(p) = |{ (i, j) : i < j and p[i] > p[j] }|`.

**Steps.** Check `p`. For each `i`, compare `p[i]` with each later item and add 1 to a `u64` count with a checked add when `p[i]` is larger. The cost is O(n²).

**Range and errors.** `InvalidInput` for `p`; `Overflow` if the count does not fit in `u64`. The empty input gives 0.

**Definition.** The code counts the pairs that the equation names, with no other step.

## is_even

**What it calculates.** Whether the permutation is even.

**Equation.** `even = (n - c) mod 2 = 0`, where `c` is the number of cycles, fixed points included.

**Steps.** Check `p`. Count the cycles with the same scan as [cycle_type](#cycle_type) (a cycle is counted at its smallest point). Return whether `n - c` is even. It does not count inversions, so it cannot overflow.

**Range and errors.** `InvalidInput` for `p`. The empty input is even.

**Source.** The cited page ("Parity of a permutation") was not read, so the equation has no source and no derivation here. The function stays in the gap list.

## cycle_type

**What it calculates.** The lengths of the cycles of `p`, largest first.

**Equation.** A cycle of `p` is an orbit `x, p(x), p(p(x)), ...` of a point `x`; its length is the number of distinct points.

**Steps.** Check `p`. For each start `s` in `0..n`, follow `p` from `s`. If the walk meets a point below `s`, the start is not the smallest point of its cycle, so it counts nothing. If the walk returns to `s`, the number of steps is the cycle length. Count the lengths, check that `out` has room for them, write them, and sort the written part in descending order. Return the count.

**Range and errors.** `InvalidInput` for `p`; `Length` for `out` if it has fewer items than there are cycles. Fixed points have length 1. The empty input has no cycles. Only the first `count` items of `out` change.

**Definition.** The cycle type is the multiset of orbit sizes of `i -> p[i]`. Each orbit has exactly one smallest point, so the scan counts each orbit one time.

## order

**What it calculates.** The least `m > 0` with `p^m` equal to the identity.

**Equation.** `order(p) = lcm(L_1, ..., L_c)` for the cycle lengths `L_i`.

**Steps.** Check `p`. Start with `r = 1`. For each cycle length `L` (same scan as [cycle_type](#cycle_type)), find `g = gcd(r, L)` by Euclid's steps and set `r = (r / g) * L` with a checked multiply.

**Range and errors.** `InvalidInput` for `p`; `Overflow` if `r` does not fit in `u128`. The empty input has order 1.

**Derivation.** Start from the definitions: `p^m(x)` is `p` applied `m` times, and `p^m` is the identity when `p^m(x) = x` for every `x`. Take a point `x` in a cycle of length `L`. The points `x, p(x), ..., p^(L-1)(x)` are distinct, and `p^L(x) = x`. So `p^m(x) = x` exactly when `L` divides `m`. Then `p^m` is the identity exactly when every cycle length divides `m`, so the least such `m > 0` is the least common multiple of the cycle lengths. The code finds the lcm one length at a time with `lcm(r, L) = (r / gcd(r, L)) * L`, which is exact because `gcd(r, L)` divides `r`.
