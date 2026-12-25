//! The binary reflected Gray code: two neighbours differ in one bit.

/// Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.
///
/// The Gray code of `value`: `value ^ (value >> 1)`.
///
/// # How it fits
///
/// [`gray_decode`] is the inverse. See [Gray code](https://en.wikipedia.org/wiki/Gray_code).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::gray::gray_encode;
/// assert_eq!(gray_encode(3), 2);
/// ```
///
/// # References
///
/// - Kind: definition.
/// - Method: `docs/methods/gray.md#gray_encode`.
/// - Gray code (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
#[must_use]
pub const fn gray_encode(value: u64) -> u64 {
    value ^ (value >> 1)
}

/// Turns a Gray code back into the number it stands for.
///
/// The number whose Gray code is `code`. It is the inverse of [`gray_encode`].
///
/// # How it fits
///
/// [`gray_encode`] is the inverse. See [Gray code](https://en.wikipedia.org/wiki/Gray_code).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::gray::{gray_decode, gray_encode};
/// assert_eq!(gray_decode(2), 3);
/// assert_eq!(gray_decode(gray_encode(1000)), 1000);
/// ```
///
/// # References
///
/// - Kind: derived.
/// - Method: `docs/methods/gray.md#gray_decode`.
/// - Gray code (web, n.d.): see-also, missing; nobody read it.
/// - Status: complete.
#[must_use]
pub const fn gray_decode(code: u64) -> u64 {
    let mut value = code;
    let mut shift = 1;
    while shift < 64 {
        value ^= value >> shift;
        shift <<= 1;
    }
    value
}
