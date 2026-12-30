//! Subsets of `0..n` with `k` items, in lexicographic order: rank, unrank and next.

use crate::Error;

const RULE: &str = "must rise strictly, with each item less than n";

/// The binomial number `C(n, k)`. `None` when the value does not fit in `u128`.
fn binomial(n: usize, k: usize) -> Option<u128> {
    if k > n {
        return Some(0);
    }
    let k = k.min(n - k);
    let base = (n - k) as u128;
    let mut result = 1_u128;
    for i in 1..=k as u128 {
        let numerator = base + i;
        let (mut a, mut b) = (numerator, i);
        while b != 0 {
            (a, b) = (b, a % b);
        }
        // Cancel the common factor first. The remaining divisor is coprime
        // to the numerator, so it divides result exactly.
        result = (result / (i / a)).checked_mul(numerator / a)?;
    }
    Some(result)
}

fn check(n: usize, items: &[usize]) -> bool {
    items.iter().all(|&x| x < n) && items.windows(2).all(|w| matches!(w, [a, b] if a < b))
}

const fn overflow() -> Error {
    Error::Overflow {
        function: "combination",
    }
}

/// Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.
///
/// The place of the subset `items` of `0..n` in the lexicographic order of all subsets with
/// the same number of items, counted from 0.
///
/// # Errors
/// [`Error::InvalidInput`] (argument `items`) when the items do not rise strictly or one is not
/// less than `n`. [`Error::Overflow`] when a binomial number does not fit in `u128`.
///
/// # How it fits
///
/// [`combination_unrank`] is the inverse. [`next_combination`] steps to the next subset.
/// The method is the [combinatorial number system](https://en.wikipedia.org/wiki/Combinatorial_number_system), which sums [binomial coefficients](https://en.wikipedia.org/wiki/Binomial_coefficient).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::combination::combination_rank;
/// assert_eq!(combination_rank(4, &[2, 3]), Ok(5));
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/combination.md#combination_rank`.
/// - Combinatorial number system (web, n.d.): formula, missing; nobody read it.
/// - Binomial coefficient (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn combination_rank(n: usize, items: &[usize]) -> Result<u128, Error> {
    if !check(n, items) {
        return Err(Error::InvalidInput {
            name: "items",
            reason: RULE,
        });
    }
    let k = items.len();
    let total = binomial(n, k).ok_or_else(overflow)?;
    let mut after = 0_u128;
    for (i, &c) in items.iter().enumerate() {
        after += binomial(n - 1 - c, k - i).ok_or_else(overflow)?;
    }
    Ok(total - 1 - after)
}

/// Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.
///
/// Writes the subset of `0..n` with `out.len()` items and the lexicographic rank `rank`.
///
/// # Errors
/// [`Error::InvalidInput`] (argument `out`) when `out` is longer than `n`; (argument `rank`)
/// when `rank` is not less than `C(n, k)`. [`Error::Overflow`] when `C(n, k)` does not fit in
/// `u128`. `out` is then unchanged.
///
/// # How it fits
///
/// [`combination_rank`] is the inverse. [`next_combination`] visits all subsets in the same order.
/// The method is the [combinatorial number system](https://en.wikipedia.org/wiki/Combinatorial_number_system).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::combination::combination_unrank;
/// let mut out = [0; 2];
/// combination_unrank(4, 5, &mut out)?;
/// assert_eq!(out, [2, 3]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/combination.md#combination_unrank`.
/// - Combinatorial number system (web, n.d.): formula, missing; nobody read it.
/// - Binomial coefficient (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn combination_unrank(n: usize, rank: u128, out: &mut [usize]) -> Result<(), Error> {
    let k = out.len();
    if k > n {
        return Err(Error::InvalidInput {
            name: "out",
            reason: "must not have more items than n",
        });
    }
    let total = binomial(n, k).ok_or_else(overflow)?;
    if rank >= total {
        return Err(Error::InvalidInput {
            name: "rank",
            reason: "must be less than the number of subsets",
        });
    }
    let mut rest = rank;
    let mut value = 0_usize;
    for (i, slot) in out.iter_mut().enumerate() {
        // The subsets that start with `value + d` follow the sum of the blocks before it. The sum of
        // the blocks is a difference of two binomials, so a binary search finds the first item.
        let j = k - i;
        let whole = binomial(n - value, j).ok_or_else(overflow)?;
        let (mut low, mut high) = (value, n - j);
        while low < high {
            let middle = low + (high - low).div_ceil(2);
            let before = whole - binomial(n - middle, j).ok_or_else(overflow)?;
            if before <= rest {
                low = middle;
            } else {
                high = middle - 1;
            }
        }
        rest -= whole - binomial(n - low, j).ok_or_else(overflow)?;
        value = low;
        *slot = value;
        value += 1;
    }
    Ok(())
}

/// Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.
///
/// Changes `items` to the next subset of `0..n` in lexicographic order. Returns `false` when
/// there is no next subset: `items` then holds the first subset `0, 1, ...`. Returns `false`
/// and changes nothing when `items` is not a valid subset of `0..n`.
///
/// # How it fits
///
/// [`combination_rank`] and [`combination_unrank`] number the same sequence. See [combination](https://en.wikipedia.org/wiki/Combination).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::combination::next_combination;
/// let mut items = [0, 3];
/// assert!(next_combination(4, &mut items));
/// assert_eq!(items, [1, 2]);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/combination.md#next_combination`.
/// - Combination (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn next_combination(n: usize, items: &mut [usize]) -> bool {
    if !check(n, items) {
        return false;
    }
    let k = items.len();
    let step = items.iter().enumerate().rposition(|(i, &c)| c < n - k + i);
    let Some(i) = step else {
        for (j, slot) in items.iter_mut().enumerate() {
            *slot = j;
        }
        return false;
    };
    let start = items.get(i).map_or(0, |&c| c + 1);
    for (value, slot) in (start..).zip(items.iter_mut().skip(i)) {
        *slot = value;
    }
    true
}
