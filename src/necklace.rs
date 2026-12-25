//! Rotation minima, necklace successors and exact orbit counts.

use crate::Error;

fn rotated(index: usize, offset: usize, len: usize) -> usize {
    if offset >= len - index {
        offset - (len - index)
    } else {
        index + offset
    }
}

/// Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.
///
/// Returns the smallest start of the lexicographically least rotation.
/// Runs in linear time and uses constant space. The empty slice returns zero.
///
/// # Errors
/// None. Every ordered slice is valid.
///
/// # How it fits
///
/// [`next_necklace`] needs its input in this standard form. See [lexicographically minimal string rotation](https://en.wikipedia.org/wiki/Lexicographically_minimal_string_rotation).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::least_rotation;
/// assert_eq!(least_rotation(&[1, 0, 1, 0]), 1);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/necklace.md#least_rotation`.
/// - Lexicographically least circular substrings (paper, 1980): algorithm, missing; nobody read it.
/// - Lexicographically minimal string rotation (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
#[must_use]
pub fn least_rotation<T: Ord>(items: &[T]) -> usize {
    let n = items.len();
    let (mut i, mut j, mut offset) = (0_usize, 1_usize, 0_usize);
    while i < n && j < n && offset < n {
        let pair = items
            .get(rotated(i, offset, n))
            .zip(items.get(rotated(j, offset, n)));
        let Some((a, b)) = pair else { break };
        match a.cmp(b) {
            core::cmp::Ordering::Equal => offset += 1,
            core::cmp::Ordering::Greater => {
                i = i.saturating_add(offset).saturating_add(1);
                if i <= j {
                    i = j.saturating_add(1);
                }
                offset = 0;
            }
            core::cmp::Ordering::Less => {
                j = j.saturating_add(offset).saturating_add(1);
                if j <= i {
                    j = i.saturating_add(1);
                }
                offset = 0;
            }
        }
    }
    i.min(j)
}

/// Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.
///
/// Writes the next necklace in lexicographic order over `0..k`.
/// Start with all zeros. A necklace is its least rotation.
/// At the last necklace, resets the slice to zero and returns `false`.
/// The empty slice has one necklace and returns `false`.
///
/// # Errors
/// Returns `InvalidInput` for zero `k`, or for `items` outside the alphabet
/// or not in least rotation. An error leaves `items` unchanged.
///
/// # How it fits
///
/// [`least_rotation`] finds the standard form that this function expects. [`necklace_count`] says how many steps there are in all.
/// See [necklace](https://en.wikipedia.org/wiki/Necklace_(combinatorics)).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::next_necklace;
/// let mut items = [0, 0, 0];
/// assert_eq!(next_necklace(2, &mut items), Ok(true));
/// assert_eq!(items, [0, 0, 1]);
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/necklace.md#next_necklace`.
/// - unknown; the title is not in the repository (paper, unknown): algorithm, missing; nobody read it.
/// - Necklace (combinatorics) (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn next_necklace(k: usize, items: &mut [usize]) -> Result<bool, Error> {
    alphabet(k)?;
    if items.iter().any(|&x| x >= k) || least_rotation(items) != 0 {
        return Err(Error::InvalidInput {
            name: "items",
            reason: "must be a least rotation with symbols below k",
        });
    }
    loop {
        let Some(index) = items.iter().rposition(|&x| x < k - 1) else {
            items.fill(0);
            return Ok(false);
        };
        if let Some(slot) = items.get_mut(index) {
            *slot += 1;
        }
        let period = index + 1;
        for j in period..items.len() {
            if let Some(value) = items.get(j % period).copied() {
                if let Some(slot) = items.get_mut(j) {
                    *slot = value;
                }
            }
        }
        if items.len() % period == 0 {
            return Ok(true);
        }
    }
}

fn alphabet(k: usize) -> Result<(), Error> {
    if k == 0 {
        Err(Error::InvalidInput {
            name: "k",
            reason: "must be positive",
        })
    } else {
        Ok(())
    }
}

fn totient(mut n: usize) -> usize {
    let mut result = n;
    let mut p = 2;
    while p <= n / p {
        if n % p == 0 {
            result -= result / p;
            while n % p == 0 {
                n /= p;
            }
        }
        p += 1;
    }
    if n > 1 {
        result -= result / n;
    }
    result
}

// Store each positive Burnside term as quotient and remainder. This permits
// numerators larger than u128 when the final count still fits.
struct Sum {
    whole: u128,
    remainder: u128,
    divisor: u128,
    function: &'static str,
}

impl Sum {
    fn term(&mut self, k: usize, exponent: usize, weight: usize) -> Result<(), Error> {
        let error = Error::Overflow {
            function: self.function,
        };
        let (mut q, mut r) = (1 / self.divisor, 1 % self.divisor);
        for factor in core::iter::repeat_n(k, exponent).chain(core::iter::once(weight)) {
            // The caller limits n to 255, so divisor <= 510. Each factor
            // fits usize. Thus this remainder product fits u128.
            let product = r * factor as u128;
            q = q
                .checked_mul(factor as u128)
                .and_then(|v| v.checked_add(product / self.divisor))
                .ok_or(error)?;
            r = product % self.divisor;
        }
        let remainder = self.remainder + r;
        self.whole = self
            .whole
            .checked_add(q)
            .and_then(|v| v.checked_add(remainder / self.divisor))
            .ok_or(error)?;
        self.remainder = remainder % self.divisor;
        Ok(())
    }
}

fn count(n: usize, k: usize, reflection: bool, function: &'static str) -> Result<u128, Error> {
    alphabet(k)?;
    if n == 0 || k == 1 {
        return Ok(1);
    }
    // For n >= 256, 2^n / (2n) already exceeds u128::MAX.
    if n >= 256 {
        return Err(Error::Overflow { function });
    }
    let mut sum = Sum {
        whole: 0,
        remainder: 0,
        divisor: n as u128 * if reflection { 2 } else { 1 },
        function,
    };
    for d in 1..=n {
        if n % d == 0 {
            sum.term(k, n / d, totient(d))?;
        }
    }
    if reflection {
        if n % 2 == 1 {
            sum.term(k, n / 2 + 1, n)?;
        } else {
            sum.term(k, n / 2 + 1, n / 2)?;
            sum.term(k, n / 2, n / 2)?;
        }
    }
    Ok(sum.whole)
}

/// Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.
///
/// Counts length `n` necklaces over `0..k` by Burnside's divisor sum.
/// The empty word counts as one necklace.
///
/// # Errors
/// Returns `InvalidInput` for zero `k`, or `Overflow` if the count exceeds u128.
///
/// # How it fits
///
/// [`bracelet_count`] also treats a flipped necklace as the same. [`next_necklace`] lists the necklaces that this function counts.
/// The method is [Burnside's lemma](https://en.wikipedia.org/wiki/Burnside%27s_lemma) with [Euler's totient](https://en.wikipedia.org/wiki/Euler%27s_totient_function).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::necklace_count;
/// assert_eq!(necklace_count(6, 2), Ok(14));
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/necklace.md#necklace_count`.
/// - Burnside's lemma (web, n.d.): formula, missing; nobody read it.
/// - Euler's totient function (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn necklace_count(n: usize, k: usize) -> Result<u128, Error> {
    count(n, k, false, "necklace_count")
}

/// Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.
///
/// Counts length `n` bracelets over `0..k`, identifying rotations and reflections.
/// Uses Burnside's divisor sum and reflection terms. The empty word counts as one.
///
/// # Errors
/// Returns `InvalidInput` for zero `k`, or `Overflow` if the count exceeds u128.
///
/// # How it fits
///
/// [`necklace_count`] counts when only turning is allowed. The method is [Burnside's lemma](https://en.wikipedia.org/wiki/Burnside%27s_lemma) with extra terms for reflections.
///
/// # Examples
/// ```
/// use ricemath_combinatorics::bracelet_count;
/// assert_eq!(bracelet_count(6, 2), Ok(13));
/// ```
///
/// # References
///
/// - Kind: textbook.
/// - Method: `docs/methods/necklace.md#bracelet_count`.
/// - Burnside's lemma (web, n.d.): formula, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn bracelet_count(n: usize, k: usize) -> Result<u128, Error> {
    count(n, k, true, "bracelet_count")
}
