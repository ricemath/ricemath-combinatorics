//! Set partitions in lexicographic order and integer partitions in descending order.

use crate::Error;

const LIMIT: usize = 25;
const WIDTH: usize = LIMIT + 1;
type Counts = [[u128; WIDTH]; WIDTH];

fn valid_growth(growth: &[usize]) -> bool {
    if growth.len() > LIMIT {
        return false;
    }
    let mut blocks = 0;
    for &value in growth {
        if value > blocks {
            return false;
        }
        blocks = blocks.max(value + 1);
    }
    true
}

// C(r, b) = b C(r - 1, b) + C(r - 1, b + 1): use an old block or a new block.
// Only entries with r + b <= n are needed. All fit for n <= 25.
fn counts(n: usize) -> Counts {
    let mut table = [[0; WIDTH]; WIDTH];
    if let Some(base) = table.first_mut() {
        base.fill(1);
    }
    for remaining in 1..=n {
        let previous = table.get(remaining - 1).copied().unwrap_or([0; WIDTH]);
        if let Some(row) = table.get_mut(remaining) {
            for (blocks, (slot, (old, new))) in row
                .iter_mut()
                .zip(previous.iter().zip(previous.iter().skip(1)))
                .enumerate()
                .take(n - remaining + 1)
            {
                *slot = blocks as u128 * old + new;
            }
        }
    }
    table
}

fn completions(table: &Counts, remaining: usize, blocks: usize) -> u128 {
    table
        .get(remaining)
        .and_then(|row| row.get(blocks))
        .copied()
        .unwrap_or(0)
}

/// Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.
///
/// Returns the rank of `growth` among restricted growth strings of the same length.
/// Ranks start at zero and use lexicographic order. The empty string has rank zero.
/// The first item is zero. Each later item is at most one above the previous maximum.
///
/// # Errors
/// Returns [`Error::InvalidInput`] with argument `growth` for an invalid string or a
/// length above 25.
///
/// # How it fits
///
/// [`set_partition_unrank`] is the inverse. [`next_set_partition`] steps to the next split.
/// The count table follows the recurrence behind the [Bell numbers](https://en.wikipedia.org/wiki/Bell_number). See [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::set_partition_rank;
/// assert_eq!(set_partition_rank(&[0, 1, 0]), Ok(2));
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/partition.md#set_partition_rank`.
/// - Bell number (web, n.d.): formula, missing; nobody read it.
/// - Partition of a set (web, n.d.): see-also, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn set_partition_rank(growth: &[usize]) -> Result<u128, Error> {
    if !valid_growth(growth) {
        return Err(Error::InvalidInput {
            name: "growth",
            reason: "must be a restricted growth string with at most 25 items",
        });
    }
    let table = counts(growth.len());
    let mut rank = 0;
    let mut blocks = 0;
    for (i, &value) in growth.iter().enumerate() {
        rank += value as u128 * completions(&table, growth.len() - i - 1, blocks);
        blocks = blocks.max(value + 1);
    }
    Ok(rank)
}

/// Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.
///
/// Writes the restricted growth string with rank `rank` and length `out.len()`.
/// Ranks start at zero and use lexicographic order. An empty output accepts rank zero.
///
/// # Errors
/// Returns [`Error::InvalidInput`] with argument `out` if its length exceeds 25,
/// or with argument `rank` if the rank is outside the range for that length.
/// Errors leave `out` unchanged.
///
/// # How it fits
///
/// [`set_partition_rank`] is the inverse. [`next_set_partition`] visits all splits in the same order.
/// See [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::set_partition_unrank;
/// let mut out = [0; 3];
/// set_partition_unrank(2, &mut out)?;
/// assert_eq!(out, [0, 1, 0]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/partition.md#set_partition_unrank`.
/// - Bell number (web, n.d.): formula, missing; nobody read it.
/// - Partition of a set (web, n.d.): see-also, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn set_partition_unrank(rank: u128, out: &mut [usize]) -> Result<(), Error> {
    let n = out.len();
    if n > LIMIT {
        return Err(Error::InvalidInput {
            name: "out",
            reason: "must have at most 25 items",
        });
    }
    let table = counts(n);
    if rank >= completions(&table, n, 0) {
        return Err(Error::InvalidInput {
            name: "rank",
            reason: "must be less than the number of set partitions for out.len()",
        });
    }
    let mut rest = rank;
    let mut blocks = 0;
    for (i, slot) in out.iter_mut().enumerate() {
        let block = completions(&table, n - i - 1, blocks);
        let mut value = 0;
        while value < blocks && rest >= block {
            rest -= block;
            value += 1;
        }
        *slot = value;
        blocks = blocks.max(value + 1);
    }
    Ok(())
}

/// Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.
///
/// Changes `growth` to the next restricted growth string in lexicographic order.
/// Returns `false` at the last string and resets it to all zeros.
/// Returns `false` for an invalid string or a length above 25, with no change.
/// The empty string has no successor.
///
/// # How it fits
///
/// [`set_partition_rank`] and [`set_partition_unrank`] number the same sequence. See [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::next_set_partition;
/// let mut growth = [0, 0, 1];
/// assert!(next_set_partition(&mut growth));
/// assert_eq!(growth, [0, 1, 0]);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/partition.md#next_set_partition`.
/// - Partition of a set (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn next_set_partition(growth: &mut [usize]) -> bool {
    if !valid_growth(growth) {
        return false;
    }
    let mut blocks = 0;
    let mut step = None;
    for (i, &value) in growth.iter().enumerate() {
        if value < blocks {
            step = Some(i);
        }
        blocks = blocks.max(value + 1);
    }
    let Some(i) = step else {
        growth.fill(0);
        return false;
    };
    if let Some(slot) = growth.get_mut(i) {
        *slot += 1;
    }
    for slot in growth.iter_mut().skip(i + 1) {
        *slot = 0;
    }
    true
}

/// Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.
///
/// Writes the next integer partition in descending lexicographic order.
/// The active prefix `parts[..len]` must contain positive, nonincreasing parts.
/// Start with `[n]` in a buffer of length `n` to visit all partitions of `n`.
/// Returns the new active length, or `None` for all ones or an empty prefix.
/// With `len = 0`, returns `Ok(None)` and leaves `parts` unchanged, even if the buffer is not empty.
/// Items after the new active prefix are unchanged. `None` leaves `parts` unchanged.
///
/// # Errors
/// Returns [`Error::Length`] with argument `parts` if `len` exceeds the buffer length
/// or the successor needs more space. Returns [`Error::InvalidInput`] with argument
/// `parts` for zero parts or an increase. Errors leave `parts` unchanged.
///
/// # How it fits
///
/// It is separate from the set functions such as [`next_set_partition`]: it splits a number, not a set.
/// See [integer partition](https://en.wikipedia.org/wiki/Partition_(number_theory)).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::next_integer_partition;
/// let mut parts = [4, 0, 0, 0];
/// assert_eq!(next_integer_partition(&mut parts, 1), Ok(Some(2)));
/// assert_eq!(parts, [3, 1, 0, 0]);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/partition.md#next_integer_partition`.
/// - Partition (number theory) (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn next_integer_partition(parts: &mut [usize], len: usize) -> Result<Option<usize>, Error> {
    let Some(active) = parts.get(..len) else {
        return Err(Error::Length {
            name: "parts",
            expected: len,
            found: parts.len(),
        });
    };
    if active.contains(&0) || !active.windows(2).all(|w| matches!(w, [a, b] if a >= b)) {
        return Err(Error::InvalidInput {
            name: "parts",
            reason: "active parts must be positive and nonincreasing",
        });
    }
    let Some(pivot) = active.iter().rposition(|&part| part > 1) else {
        return Ok(None);
    };
    let value = active.get(pivot).copied().unwrap_or(2) - 1;
    // There are len - pivot - 1 trailing ones. Add the unit removed from the pivot.
    let rest = len - pivot;
    let full = rest / value;
    let tail = rest % value;
    // For value >= 2, the new length is at most len + 1. For value == 1,
    // the prefix would need len + 1 slots. Saturation reports a short buffer.
    let needed = (pivot + 1)
        .saturating_add(full)
        .saturating_add(usize::from(tail != 0));
    if needed > parts.len() {
        return Err(Error::Length {
            name: "parts",
            expected: needed,
            found: parts.len(),
        });
    }
    for (i, slot) in parts.iter_mut().enumerate().take(needed).skip(pivot) {
        *slot = if i + 1 == needed && tail != 0 {
            tail
        } else {
            value
        };
    }
    Ok(Some(needed))
}
