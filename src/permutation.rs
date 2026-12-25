//! Permutations of `0..n`: lexicographic rank, the permutation of a rank, and the next one.

use crate::Error;

/// The longest permutation that [`rank`] and [`unrank`] accept: `34!` is less than `2^128`.
pub const MAX_LEN: usize = 34;

const RULE: &str = "must hold each of 0..n one time, with n at most 34";

/// Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.
///
/// The place of `permutation` in the lexicographic order of all permutations of `0..n`,
/// counted from 0.
///
/// # Errors
/// [`Error::InvalidInput`] when the slice is not a permutation of `0..n` or `n` is above
/// [`MAX_LEN`].
///
/// # How it fits
///
/// [`unrank`] is the inverse: it turns the number back into the permutation. [`next_permutation`] steps to the next arrangement without numbers.
/// The method is a mixed-radix count, as in the [Lehmer code](https://en.wikipedia.org/wiki/Lehmer_code) and the [factorial number system](https://en.wikipedia.org/wiki/Factorial_number_system).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::permutation::rank;
/// assert_eq!(rank(&[2, 0, 1]), Ok(4));
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/permutation.md#rank`.
/// - Lehmer code (web, n.d.): formula, missing; nobody read it.
/// - Factorial number system (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn rank(permutation: &[usize]) -> Result<u128, Error> {
    let n = permutation.len();
    let invalid = Error::InvalidInput {
        name: "permutation",
        reason: RULE,
    };
    if n > MAX_LEN {
        return Err(invalid);
    }
    let mut used = 0_u64;
    let mut result = 0_u128;
    for (i, &value) in permutation.iter().enumerate() {
        if value >= n || used >> value & 1 == 1 {
            return Err(invalid);
        }
        let below = (0..value).filter(|&v| used >> v & 1 == 0).count();
        result = result * (n - i) as u128 + below as u128;
        used |= 1 << value;
    }
    Ok(result)
}

/// Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.
///
/// Writes the permutation of `0..out.len()` with the lexicographic rank `rank`.
///
/// # Errors
/// [`Error::InvalidInput`] when `out` is longer than [`MAX_LEN`] or `rank` is not less than
/// the number of permutations. `out` is then unchanged.
///
/// # How it fits
///
/// [`rank`] is the inverse. Use [`next_permutation`] to walk through all permutations in order.
/// The method divides by factorials, as in the [factorial number system](https://en.wikipedia.org/wiki/Factorial_number_system).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::permutation::unrank;
/// let mut out = [0; 3];
/// unrank(4, &mut out)?;
/// assert_eq!(out, [2, 0, 1]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/permutation.md#unrank`.
/// - Factorial number system (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn unrank(rank: u128, out: &mut [usize]) -> Result<(), Error> {
    let n = out.len();
    if n > MAX_LEN {
        return Err(Error::InvalidInput {
            name: "out",
            reason: "must have at most 34 items",
        });
    }
    let mut block: u128 = (1..=n as u128).product();
    if rank >= block {
        return Err(Error::InvalidInput {
            name: "rank",
            reason: "must be less than the number of permutations",
        });
    }
    let mut used = 0_u64;
    let mut rest = rank;
    for (i, slot) in out.iter_mut().enumerate() {
        block /= (n - i) as u128;
        let mut skip = rest / block;
        rest %= block;
        for value in (0..n).filter(|&v| used >> v & 1 == 0) {
            if skip == 0 {
                *slot = value;
                break;
            }
            skip -= 1;
        }
        used |= 1 << *slot;
    }
    Ok(())
}

/// Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.
///
/// Changes `items` to the next arrangement in lexicographic order. Returns `false`, and sorts
/// `items`, when it was the last one. Equal items are permitted: each different arrangement
/// comes one time.
///
/// # How it fits
///
/// [`rank`] and [`unrank`] number the same sequence. The method is the classic successor step described in [Permutation](https://en.wikipedia.org/wiki/Permutation#Generation_in_lexicographic_order).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::permutation::next_permutation;
/// let mut items = [1, 1, 2];
/// assert!(next_permutation(&mut items));
/// assert_eq!(items, [1, 2, 1]);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/permutation.md#next_permutation`.
/// - Permutation (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn next_permutation<T: Ord>(items: &mut [T]) -> bool {
    let rise = items
        .windows(2)
        .rposition(|pair| matches!(pair, [a, b] if a < b));
    let Some(i) = rise else {
        items.reverse();
        return false;
    };
    let (head, tail) = items.split_at_mut(i + 1);
    if let Some(pivot) = head.last_mut() {
        if let Some(next) = tail.iter_mut().rev().find(|x| **x > *pivot) {
            core::mem::swap(pivot, next);
        }
    }
    tail.reverse();
    true
}
