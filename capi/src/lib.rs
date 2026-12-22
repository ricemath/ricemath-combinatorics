//! C interface of `ricemath-combinatorics`.
//!
//! Each export is `rm_combinatorics_<name>` and returns an `i32` status: 0 is success.
//! The last argument is an optional detail struct. Slices are a pointer and a length.
//! On an error the outputs are unchanged. No panic crosses the boundary.
//! `unsafe` is only used at the C boundary, each time with a `// SAFETY:` comment.

use core::fmt::Write as _;
use core::slice;
use ricemath_combinatorics as rc;
use rc::Error;
use core::panic::AssertUnwindSafe;
use std::panic::catch_unwind;

/// Status: success.
pub const RM_OK: i32 = 0;
/// Status: an input breaks a rule.
pub const RM_INVALID_INPUT: i32 = 1;
/// Status: a buffer is too short or has the wrong length.
pub const RM_LENGTH: i32 = 2;
/// Status: the result does not fit.
pub const RM_OVERFLOW: i32 = 3;
/// Status: a pointer is null.
pub const RM_NULL_POINTER: i32 = 4;
/// Status: an internal error.
pub const RM_INTERNAL: i32 = 5;

/// A 128-bit unsigned integer as two 64-bit parts.
#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct U128 {
    /// The low 64 bits.
    pub lo: u64,
    /// The high 64 bits.
    pub hi: u64,
}

impl U128 {
    const fn get(self) -> u128 {
        ((self.hi as u128) << 64) | self.lo as u128
    }
    fn new(v: u128) -> Self {
        Self {
            lo: u64::try_from(v & u128::from(u64::MAX)).unwrap_or(0),
            hi: u64::try_from(v >> 64).unwrap_or(0),
        }
    }
}

/// The detail of an error: the kind, the argument name and the reason, as C strings.
#[repr(C)]
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Detail {
    /// The status kind.
    pub kind: i32,
    /// The argument name, ends with a zero byte.
    pub name: [u8; 32],
    /// The reason, ends with a zero byte.
    pub reason: [u8; 96],
}

struct Fill<'a> {
    buf: &'a mut [u8],
    at: usize,
}

impl core::fmt::Write for Fill<'_> {
    fn write_str(&mut self, s: &str) -> core::fmt::Result {
        for &b in s.as_bytes() {
            if self.at + 1 < self.buf.len() {
                if let Some(slot) = self.buf.get_mut(self.at) {
                    *slot = b;
                }
                self.at += 1;
            }
        }
        Ok(())
    }
}

enum Fail {
    Lib(Error),
    Null(&'static str),
    Bad(&'static str, &'static str),
    Internal,
}

impl From<Error> for Fail {
    fn from(e: Error) -> Self {
        Self::Lib(e)
    }
}

type Res = Result<(), Fail>;

fn describe(f: &Fail) -> Detail {
    let mut d = Detail {
        kind: RM_INTERNAL,
        name: [0; 32],
        reason: [0; 96],
    };
    let mut name = Fill {
        buf: &mut d.name,
        at: 0,
    };
    let mut reason = Fill {
        buf: &mut d.reason,
        at: 0,
    };
    let kind = match f {
        Fail::Lib(Error::InvalidInput { name: n, reason: r }) | Fail::Bad(n, r) => {
            let _ = name.write_str(n);
            let _ = reason.write_str(r);
            RM_INVALID_INPUT
        }
        Fail::Lib(Error::Length {
            name: n,
            expected,
            found,
        }) => {
            let _ = name.write_str(n);
            let _ = write!(reason, "length {found}, expected {expected}");
            RM_LENGTH
        }
        Fail::Lib(Error::Overflow { function }) => {
            let _ = name.write_str(function);
            let _ = reason.write_str("the value does not fit");
            RM_OVERFLOW
        }
        Fail::Null(n) => {
            let _ = name.write_str(n);
            let _ = reason.write_str("must not be null");
            RM_NULL_POINTER
        }
        Fail::Lib(_) | Fail::Internal => {
            let _ = reason.write_str("internal error");
            RM_INTERNAL
        }
    };
    d.kind = kind;
    d
}

/// Runs `f`, turns a failure or a panic into a status and fills the detail.
fn run(detail: *mut Detail, f: impl FnOnce() -> Res) -> i32 {
    let result = catch_unwind(AssertUnwindSafe(f)).unwrap_or(Err(Fail::Internal));
    match result {
        Ok(()) => RM_OK,
        Err(fail) => {
            let d = describe(&fail);
            // SAFETY: the caller gives null or a valid, writable detail struct.
            if let Some(slot) = unsafe { detail.as_mut() } {
                *slot = d;
            }
            d.kind
        }
    }
}

/// A read slice: null is allowed only with length 0.
///
/// # Safety
/// A non-null `p` must be valid for reads of `n` items.
unsafe fn ro<'a, T>(p: *const T, n: usize, name: &'static str) -> Result<&'a [T], Fail> {
    if n == 0 {
        return Ok(&[]);
    }
    if p.is_null() {
        return Err(Fail::Null(name));
    }
    // SAFETY: not null, and the caller promises `n` valid items.
    Ok(unsafe { slice::from_raw_parts(p, n) })
}

/// A write slice: null is allowed only with length 0.
///
/// # Safety
/// A non-null `p` must be valid for reads and writes of `n` items.
unsafe fn rw<'a, T>(p: *mut T, n: usize, name: &'static str) -> Result<&'a mut [T], Fail> {
    if n == 0 {
        return Ok(&mut []);
    }
    if p.is_null() {
        return Err(Fail::Null(name));
    }
    // SAFETY: not null, and the caller promises `n` valid items.
    Ok(unsafe { slice::from_raw_parts_mut(p, n) })
}

/// A scalar output slot.
///
/// # Safety
/// A non-null `p` must be valid for writes.
unsafe fn slot<'a, T>(p: *mut T, name: &'static str) -> Result<&'a mut T, Fail> {
    // SAFETY: `as_mut` checks for null, and the caller promises a valid slot.
    unsafe { p.as_mut() }.ok_or(Fail::Null(name))
}

fn flag(b: bool) -> i32 {
    i32::from(b)
}

fn bad(name: &'static str, reason: &'static str) -> Fail {
    Fail::Bad(name, reason)
}

fn strictly_below(n: usize, items: &[usize]) -> Res {
    if items.iter().all(|&x| x < n) && items.windows(2).all(|w| matches!(w, [a, b] if a < b)) {
        Ok(())
    } else {
        Err(bad(
            "items",
            "must rise strictly with every item below n",
        ))
    }
}

fn growth_ok(growth: &[usize]) -> Res {
    let mut blocks = 0;
    for &value in growth {
        if value > blocks || growth.len() > 25 {
            return Err(bad(
                "growth",
                "must be a restricted growth string with at most 25 items",
            ));
        }
        blocks = blocks.max(value + 1);
    }
    Ok(())
}

// Every export below has the same rule for its arguments. The `# Safety` section is the same.

/// The rank of a permutation of `0..p_len`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_permutation_rank(
    p: *const usize,
    p_len: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::permutation::rank(p)?);
        Ok(())
    })
}

/// The permutation of `0..out_len` with the given rank.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_permutation_unrank(
    rank: U128,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::permutation::unrank(rank.get(), out)?)
    })
}

/// The next permutation of the items in lexicographic order. `has_next` is 0 at the last one.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_next_permutation(
    items: *mut u64,
    items_len: usize,
    has_next: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let items = unsafe { rw(items, items_len, "items")? };
        // SAFETY: the caller upholds the contract of this function.
        let has_next = unsafe { slot(has_next, "has_next")? };
        *has_next = flag(rc::permutation::next_permutation(items));
        Ok(())
    })
}

/// The inverse of a permutation. `out_len` must be at least `p_len`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_inverse(
    p: *const usize,
    p_len: usize,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::inverse(p, out)?)
    })
}

/// The product `out[i] = p[q[i]]`. `out_len` must be at least `p_len`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_compose(
    p: *const usize,
    p_len: usize,
    q: *const usize,
    q_len: usize,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let q = unsafe { ro(q, q_len, "q")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::compose(p, q, out)?)
    })
}

/// The number of inversions of a permutation.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_inversions(
    p: *const usize,
    p_len: usize,
    out: *mut u64,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = rc::inversions(p)?;
        Ok(())
    })
}

/// Whether a permutation is even: 1 for even, 0 for odd.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_is_even(
    p: *const usize,
    p_len: usize,
    out: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = flag(rc::is_even(p)?);
        Ok(())
    })
}

/// The cycle lengths, largest first, in `out`. `count` gets the number of cycles.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_cycle_type(
    p: *const usize,
    p_len: usize,
    out: *mut usize,
    out_len: usize,
    count: *mut usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        // SAFETY: the caller upholds the contract of this function.
        let count = unsafe { slot(count, "count")? };
        *count = rc::cycle_type(p, out)?;
        Ok(())
    })
}

/// The order of a permutation.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_order(
    p: *const usize,
    p_len: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let p = unsafe { ro(p, p_len, "p")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::order(p)?);
        Ok(())
    })
}

/// The rank of a k-subset of `0..n`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_combination_rank(
    n: usize,
    items: *const usize,
    items_len: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let items = unsafe { ro(items, items_len, "items")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::combination_rank(n, items)?);
        Ok(())
    })
}

/// The k-subset of `0..n` with the given rank, with k = `out_len`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_combination_unrank(
    n: usize,
    rank: U128,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::combination_unrank(n, rank.get(), out)?)
    })
}

/// The next k-subset in lexicographic order. `has_next` is 0 at the last one.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_next_combination(
    n: usize,
    items: *mut usize,
    items_len: usize,
    has_next: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let items = unsafe { rw(items, items_len, "items")? };
        // SAFETY: the caller upholds the contract of this function.
        let has_next = unsafe { slot(has_next, "has_next")? };
        strictly_below(n, items)?;
        *has_next = flag(rc::next_combination(n, items));
        Ok(())
    })
}

/// The binary Gray code of a value.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_gray_encode(
    value: u64,
    out: *mut u64,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = rc::gray_encode(value);
        Ok(())
    })
}

/// The value of a binary Gray code.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_gray_decode(
    code: u64,
    out: *mut u64,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = rc::gray_decode(code);
        Ok(())
    })
}

/// The rank of a set partition, given as a restricted growth string of at most 25 items.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_set_partition_rank(
    growth: *const usize,
    growth_len: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let growth = unsafe { ro(growth, growth_len, "growth")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::set_partition_rank(growth)?);
        Ok(())
    })
}

/// The set partition of `out_len` items with the given rank, as a growth string.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_set_partition_unrank(
    rank: U128,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::set_partition_unrank(rank.get(), out)?)
    })
}

/// The next growth string. `has_next` is 0 at the last one.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_next_set_partition(
    growth: *mut usize,
    growth_len: usize,
    has_next: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let growth = unsafe { rw(growth, growth_len, "growth")? };
        // SAFETY: the caller upholds the contract of this function.
        let has_next = unsafe { slot(has_next, "has_next")? };
        growth_ok(growth)?;
        *has_next = flag(rc::next_set_partition(growth));
        Ok(())
    })
}

/// The next integer partition. `has_next` is 0 at the last one. `new_len` gets the new
/// number of parts when `has_next` is 1.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_next_integer_partition(
    parts: *mut usize,
    parts_len: usize,
    len: usize,
    new_len: *mut usize,
    has_next: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let parts = unsafe { rw(parts, parts_len, "parts")? };
        // SAFETY: the caller upholds the contract of this function.
        let new_len = unsafe { slot(new_len, "new_len")? };
        // SAFETY: the caller upholds the contract of this function.
        let has_next = unsafe { slot(has_next, "has_next")? };
        let next = rc::next_integer_partition(parts, len)?;
        *has_next = flag(next.is_some());
        if let Some(n) = next {
            *new_len = n;
        }
        Ok(())
    })
}

/// The start of the least rotation of the items.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_least_rotation(
    items: *const u64,
    items_len: usize,
    out: *mut usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let items = unsafe { ro(items, items_len, "items")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = rc::least_rotation(items);
        Ok(())
    })
}

/// The next necklace over k symbols. `has_next` is 0 at the last one.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_next_necklace(
    k: usize,
    items: *mut usize,
    items_len: usize,
    has_next: *mut i32,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let items = unsafe { rw(items, items_len, "items")? };
        // SAFETY: the caller upholds the contract of this function.
        let has_next = unsafe { slot(has_next, "has_next")? };
        *has_next = flag(rc::next_necklace(k, items)?);
        Ok(())
    })
}

/// The number of necklaces of length n over k symbols.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_necklace_count(
    n: usize,
    k: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::necklace_count(n, k)?);
        Ok(())
    })
}

/// The number of bracelets of length n over k symbols.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_bracelet_count(
    n: usize,
    k: usize,
    out: *mut U128,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { slot(out, "out")? };
        *out = U128::new(rc::bracelet_count(n, k)?);
        Ok(())
    })
}

/// The Pruefer code of a tree with n vertices. `edges` has 2 (n - 1) items.
/// `work_len` must be at least n and `out_len` at least n - 2.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_prufer_encode(
    n: usize,
    edges: *const usize,
    edges_len: usize,
    work: *mut usize,
    work_len: usize,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let edges = unsafe { ro(edges, edges_len, "edges")? };
        // SAFETY: the caller upholds the contract of this function.
        let work = unsafe { rw(work, work_len, "work")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::prufer_encode(n, edges, work, out)?)
    })
}

/// The edges of the tree of a Pruefer code. The tree has `code_len + 2` vertices.
/// `work_len` must be at least `code_len + 2` and `out_len` at least `2 (code_len + 1)`.
///
/// # Safety
/// Each non-null pointer is valid for its length. `detail` is null or valid.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn rm_combinatorics_prufer_decode(
    code: *const usize,
    code_len: usize,
    work: *mut usize,
    work_len: usize,
    out: *mut usize,
    out_len: usize,
    detail: *mut Detail,
) -> i32 {
    run(detail, || {
        // SAFETY: the caller upholds the contract of this function.
        let code = unsafe { ro(code, code_len, "code")? };
        // SAFETY: the caller upholds the contract of this function.
        let work = unsafe { rw(work, work_len, "work")? };
        // SAFETY: the caller upholds the contract of this function.
        let out = unsafe { rw(out, out_len, "out")? };
        Ok(rc::prufer_decode(code, work, out)?)
    })
}
