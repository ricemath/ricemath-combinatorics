//! Arithmetic on permutations of `0..p.len()`, with caller-owned output buffers.

use crate::Error;

fn validate(p: &[usize], name: &'static str) -> Result<(), Error> {
    for (i, &value) in p.iter().enumerate() {
        if value >= p.len() || p.iter().take(i).any(|&earlier| earlier == value) {
            return Err(Error::InvalidInput {
                name,
                reason: "must hold each of 0..n one time",
            });
        }
    }
    Ok(())
}

fn capacity(out: &[usize], expected: usize) -> Result<(), Error> {
    if out.len() < expected {
        return Err(Error::Length {
            name: "out",
            expected,
            found: out.len(),
        });
    }
    Ok(())
}

// Only the smallest point of a cycle gives its length. The input is validated first.
fn cycle_length(p: &[usize], start: usize) -> Option<usize> {
    let mut current = start;
    let mut length = 0;
    while let Some(&next) = p.get(current) {
        length += 1;
        if next <= start {
            return (next == start).then_some(length);
        }
        current = next;
    }
    None
}

fn lengths(p: &[usize]) -> impl Iterator<Item = usize> + '_ {
    (0..p.len()).filter_map(|start| cycle_length(p, start))
}

/// Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.
///
/// Writes the inverse of `p`: `out[p[i]] = i`.
/// Items after `p.len()` in `out` are unchanged. The empty permutation is valid.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` if it is not a permutation of `0..p.len()`.
/// [`Error::Length`] names `out` if it has fewer than `p.len()` items.
/// On error, `out` is unchanged.
///
/// # How it fits
///
/// [`compose`] with the inverse gives the identity. [`order`] tells how many repeats of `p` also give the identity.
/// See [inverse of a permutation](https://en.wikipedia.org/wiki/Permutation#Product_and_inverse).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::inverse;
/// let mut out = [0; 3];
/// inverse(&[2, 0, 1], &mut out)?;
/// assert_eq!(out, [1, 2, 0]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: definition.
/// - Method: `docs/methods/arithmetic.md#inverse`.
/// - Permutation (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
pub fn inverse(p: &[usize], out: &mut [usize]) -> Result<(), Error> {
    validate(p, "p")?;
    capacity(out, p.len())?;
    for (i, &value) in p.iter().enumerate() {
        if let Some(slot) = out.get_mut(value) {
            *slot = i;
        }
    }
    Ok(())
}

/// Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.
///
/// Writes the product `out[i] = p[q[i]]` for permutations of the same length.
/// Items after `p.len()` in `out` are unchanged. Empty inputs are valid.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` or `q` if it is not a permutation.
/// [`Error::Length`] names `q` if its length differs from `p.len()`, or `out`
/// if it has fewer than `p.len()` items. On error, `out` is unchanged.
///
/// # How it fits
///
/// [`inverse`] gives the partner that cancels a permutation. [`order`] and [`cycle_type`] describe what repeated composition does.
/// See [function composition](https://en.wikipedia.org/wiki/Permutation#Product_and_inverse) of permutations.
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::compose;
/// let mut out = [0; 3];
/// compose(&[2, 0, 1], &[1, 0, 2], &mut out)?;
/// assert_eq!(out, [0, 2, 1]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: definition.
/// - Method: `docs/methods/arithmetic.md#compose`.
/// - Permutation (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
pub fn compose(p: &[usize], q: &[usize], out: &mut [usize]) -> Result<(), Error> {
    validate(p, "p")?;
    if q.len() != p.len() {
        return Err(Error::Length {
            name: "q",
            expected: p.len(),
            found: q.len(),
        });
    }
    validate(q, "q")?;
    capacity(out, p.len())?;
    for (&index, slot) in q.iter().zip(out.iter_mut()) {
        if let Some(&value) = p.get(index) {
            *slot = value;
        }
    }
    Ok(())
}

/// Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.
///
/// Counts pairs `i < j` for which `p[i] > p[j]`. The empty input has zero pairs.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` if it is not a permutation of `0..p.len()`.
/// [`Error::Overflow`] if the count does not fit in `u64`.
///
/// # How it fits
///
/// [`is_even`] gives only the parity of this count, and is cheaper. [`crate::permutation::rank`] numbers the same permutation by dictionary order.
/// See [inversion](https://en.wikipedia.org/wiki/Inversion_(discrete_mathematics)). The code compares every pair.
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::inversions;
/// assert_eq!(inversions(&[2, 0, 1]), Ok(2));
/// ```
///
/// # References
///
/// - Kind: definition.
/// - Method: `docs/methods/arithmetic.md#inversions`.
/// - Inversion (discrete mathematics) (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
pub fn inversions(p: &[usize]) -> Result<u64, Error> {
    validate(p, "p")?;
    let mut count = 0_u64;
    for (i, &value) in p.iter().enumerate() {
        for &later in p.iter().skip(i + 1) {
            if value > later {
                count = count.checked_add(1).ok_or(Error::Overflow {
                    function: "inversions",
                })?;
            }
        }
    }
    Ok(count)
}

/// Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.
///
/// Returns whether the number of inversions is even. The empty input is even.
/// Computes parity from the number of cycles, without a bounded inversion count.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` if it is not a permutation of `0..p.len()`.
///
/// # How it fits
///
/// It agrees with the parity of [`inversions`]. [`cycle_type`] gives the cycles that this function counts.
/// See [parity of a permutation](https://en.wikipedia.org/wiki/Parity_of_a_permutation): the parity is the length minus the number of cycles, taken mod 2.
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::is_even;
/// assert_eq!(is_even(&[1, 0, 2]), Ok(false));
/// ```
///
/// # References
///
/// - Kind: published.
/// - Method: `docs/methods/arithmetic.md#is_even`.
/// - Parity of a permutation (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn is_even(p: &[usize]) -> Result<bool, Error> {
    validate(p, "p")?;
    Ok((p.len() - lengths(p).count()) % 2 == 0)
}

/// Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.
///
/// Writes the cycle lengths of `p`, largest first, and returns their count.
/// Fixed points have length one. The empty input has no cycles.
/// Only the first returned-count items of `out` change.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` if it is not a permutation of `0..p.len()`.
/// [`Error::Length`] names `out` if it has fewer items than the number of cycles.
/// On error, `out` is unchanged.
///
/// # How it fits
///
/// [`order`] takes the least common multiple of these lengths. [`is_even`] uses their count.
/// See [cyclic permutation](https://en.wikipedia.org/wiki/Cyclic_permutation) and [cycle type](https://en.wikipedia.org/wiki/Permutation#Cycle_type).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::cycle_type;
/// let mut out = [0; 3];
/// assert_eq!(cycle_type(&[1, 0, 2], &mut out), Ok(2));
/// assert_eq!(out, [2, 1, 0]);
/// ```
///
/// # References
///
/// - Kind: definition.
/// - Method: `docs/methods/arithmetic.md#cycle_type`.
/// - Cyclic permutation (web, n.d.): see-also, missing; nobody read it.
/// - Permutation (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
pub fn cycle_type(p: &[usize], out: &mut [usize]) -> Result<usize, Error> {
    validate(p, "p")?;
    let count = lengths(p).count();
    capacity(out, count)?;
    for (slot, length) in out.iter_mut().zip(lengths(p)) {
        *slot = length;
    }
    if let Some(written) = out.get_mut(..count) {
        written.sort_unstable_by(|a, b| b.cmp(a));
    }
    Ok(count)
}

/// Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.
///
/// Returns the least common multiple of the cycle lengths of `p`.
/// This is the least positive power whose product is the identity.
/// The empty input has order one. Multiplication is checked for overflow.
///
/// # Errors
/// [`Error::InvalidInput`] names `p` if it is not a permutation of `0..p.len()`.
/// [`Error::Overflow`] if the order does not fit in `u128`.
///
/// # How it fits
///
/// [`cycle_type`] shows the cycle lengths that this function combines. [`compose`] repeats a permutation by hand.
/// See [order of a group element](https://en.wikipedia.org/wiki/Order_(group_theory)) and [least common multiple](https://en.wikipedia.org/wiki/Least_common_multiple).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::arithmetic::order;
/// assert_eq!(order(&[1, 2, 0, 4, 3]), Ok(6));
/// ```
///
/// # References
///
/// - Kind: derived.
/// - Method: `docs/methods/arithmetic.md#order`.
/// - Order (group theory) (web, n.d.): see-also, missing; nobody read it.
/// - Least common multiple (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
pub fn order(p: &[usize]) -> Result<u128, Error> {
    validate(p, "p")?;
    let mut result = 1_u128;
    for length in lengths(p) {
        let length = length as u128;
        let (mut a, mut b) = (result, length);
        while b != 0 {
            (a, b) = (b, a % b);
        }
        result = (result / a)
            .checked_mul(length)
            .ok_or(Error::Overflow { function: "order" })?;
    }
    Ok(result)
}
