//! WebAssembly module of `ricemath-combinatorics`, without `wasm-bindgen`.
//!
//! The module has five exports:
//!
//! - `rmc_reserve(words)` makes one buffer of `words` 64-bit words and returns its address.
//!   The caller writes the input words at the start and leaves room for the output words.
//! - `rmc_call(id, in_len, out_len)` runs function number `id`. It reads `in_len` words and
//!   writes `out_len` words after them. It returns 0 or an error kind (see `KINDS`).
//! - `rmc_error_ptr()` and `rmc_error_len()` give the text `kind<TAB>argument<TAB>reason`
//!   of the last error, as UTF-8.
//! - `rmc_release()` gives the memory back. The caller runs it after each call, also after an error.
//!
//! The only unsafe use is the 5 exports above, each marked `#[unsafe(no_mangle)]`. There is no
//! other unsafe code. The buffer belongs to the module.

use rc::Error;
use ricemath_combinatorics as rc;
use std::sync::{Mutex, MutexGuard, PoisonError};

static BUFFER: Mutex<Vec<u64>> = Mutex::new(Vec::new());
static FAILURE: Mutex<String> = Mutex::new(String::new());

/// The names of the error kinds, by status number minus one.
pub const KINDS: [&str; 4] = ["invalid_input", "length", "overflow", "internal"];

enum Fail {
    Lib(Error),
    Bad(&'static str, &'static str),
}

impl From<Error> for Fail {
    fn from(e: Error) -> Self {
        Self::Lib(e)
    }
}

type Res = Result<(), Fail>;
type Op = fn(&[u64], &mut [u64]) -> Res;

fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(PoisonError::into_inner)
}

fn word(x: usize) -> u64 {
    u64::try_from(x).unwrap_or(u64::MAX)
}

fn address(p: *const u8) -> u32 {
    u32::try_from(p.addr()).unwrap_or(0)
}

fn bad(name: &'static str, reason: &'static str) -> Fail {
    Fail::Bad(name, reason)
}

fn arg(inp: &[u64], at: usize, name: &'static str) -> Result<u64, Fail> {
    inp.get(at).copied().ok_or_else(|| bad(name, "is missing"))
}

fn size(inp: &[u64], at: usize, name: &'static str) -> Result<usize, Fail> {
    usize::try_from(arg(inp, at, name)?).map_err(|_| bad(name, "does not fit in usize"))
}

fn big(inp: &[u64], at: usize, name: &'static str) -> Result<u128, Fail> {
    let lo = arg(inp, at, name)?;
    let hi = arg(inp, at + 1, name)?;
    Ok((u128::from(hi) << 64) | u128::from(lo))
}

fn tail(inp: &[u64], from: usize) -> &[u64] {
    inp.get(from..).unwrap_or(&[])
}

fn indices(words: &[u64], name: &'static str) -> Result<Vec<usize>, Fail> {
    words
        .iter()
        .map(|&w| usize::try_from(w).map_err(|_| bad(name, "does not fit in usize")))
        .collect()
}

fn put(out: &mut [u64], at: usize, v: u64) -> Res {
    *out.get_mut(at)
        .ok_or_else(|| bad("out", "buffer too short"))? = v;
    Ok(())
}

fn put_big(out: &mut [u64], at: usize, v: u128) -> Res {
    put(
        out,
        at,
        u64::try_from(v & u128::from(u64::MAX)).unwrap_or(0),
    )?;
    put(out, at + 1, u64::try_from(v >> 64).unwrap_or(0))
}

fn put_list(out: &mut [u64], at: usize, items: &[usize]) -> Res {
    for (i, &x) in items.iter().enumerate() {
        put(out, at + i, word(x))?;
    }
    Ok(())
}

fn put_words(out: &mut [u64], at: usize, items: &[u64]) -> Res {
    for (i, &x) in items.iter().enumerate() {
        put(out, at + i, x)?;
    }
    Ok(())
}

fn strictly_below(n: usize, items: &[usize]) -> Res {
    if items.iter().all(|&x| x < n) && items.windows(2).all(|w| matches!(w, [a, b] if a < b)) {
        Ok(())
    } else {
        Err(bad("items", "must rise strictly with every item below n"))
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

fn permutation_rank(i: &[u64], o: &mut [u64]) -> Res {
    put_big(o, 0, rc::permutation::rank(&indices(i, "p")?)?)
}

fn permutation_unrank(i: &[u64], o: &mut [u64]) -> Res {
    let mut v = vec![0; o.len()];
    rc::permutation::unrank(big(i, 0, "rank")?, &mut v)?;
    put_list(o, 0, &v)
}

fn next_permutation(i: &[u64], o: &mut [u64]) -> Res {
    let mut items = i.to_vec();
    put(
        o,
        0,
        u64::from(rc::permutation::next_permutation(&mut items)),
    )?;
    put_words(o, 1, &items)
}

fn inverse(i: &[u64], o: &mut [u64]) -> Res {
    let mut v = vec![0; o.len()];
    rc::inverse(&indices(i, "p")?, &mut v)?;
    put_list(o, 0, &v)
}

fn compose(i: &[u64], o: &mut [u64]) -> Res {
    let body = tail(i, 1);
    let (p, q) = body.split_at(size(i, 0, "p")?.min(body.len()));
    let mut v = vec![0; o.len()];
    rc::compose(&indices(p, "p")?, &indices(q, "q")?, &mut v)?;
    put_list(o, 0, &v)
}

fn inversions(i: &[u64], o: &mut [u64]) -> Res {
    put(o, 0, rc::inversions(&indices(i, "p")?)?)
}

fn is_even(i: &[u64], o: &mut [u64]) -> Res {
    put(o, 0, u64::from(rc::is_even(&indices(i, "p")?)?))
}

fn cycle_type(i: &[u64], o: &mut [u64]) -> Res {
    let mut v = vec![0; o.len().saturating_sub(1)];
    let count = rc::cycle_type(&indices(i, "p")?, &mut v)?;
    put(o, 0, word(count))?;
    put_list(o, 1, &v)
}

fn order(i: &[u64], o: &mut [u64]) -> Res {
    put_big(o, 0, rc::order(&indices(i, "p")?)?)
}

fn combination_rank(i: &[u64], o: &mut [u64]) -> Res {
    let n = size(i, 0, "n")?;
    let items = indices(tail(i, 1), "items")?;
    put_big(o, 0, rc::combination_rank(n, &items)?)
}

fn combination_unrank(i: &[u64], o: &mut [u64]) -> Res {
    let mut v = vec![0; o.len()];
    rc::combination_unrank(size(i, 0, "n")?, big(i, 1, "rank")?, &mut v)?;
    put_list(o, 0, &v)
}

fn next_combination(i: &[u64], o: &mut [u64]) -> Res {
    let n = size(i, 0, "n")?;
    let mut items = indices(tail(i, 1), "items")?;
    strictly_below(n, &items)?;
    put(o, 0, u64::from(rc::next_combination(n, &mut items)))?;
    put_list(o, 1, &items)
}

fn gray_encode(i: &[u64], o: &mut [u64]) -> Res {
    put(o, 0, rc::gray_encode(arg(i, 0, "value")?))
}

fn gray_decode(i: &[u64], o: &mut [u64]) -> Res {
    put(o, 0, rc::gray_decode(arg(i, 0, "code")?))
}

fn set_partition_rank(i: &[u64], o: &mut [u64]) -> Res {
    let growth = indices(i, "growth")?;
    growth_ok(&growth)?;
    put_big(o, 0, rc::set_partition_rank(&growth)?)
}

fn set_partition_unrank(i: &[u64], o: &mut [u64]) -> Res {
    let mut v = vec![0; o.len()];
    rc::set_partition_unrank(big(i, 0, "rank")?, &mut v)?;
    put_list(o, 0, &v)
}

fn next_set_partition(i: &[u64], o: &mut [u64]) -> Res {
    let mut growth = indices(i, "growth")?;
    growth_ok(&growth)?;
    put(o, 0, u64::from(rc::next_set_partition(&mut growth)))?;
    put_list(o, 1, &growth)
}

fn next_integer_partition(i: &[u64], o: &mut [u64]) -> Res {
    let len = size(i, 0, "len")?;
    let mut parts = indices(tail(i, 1), "parts")?;
    let next = rc::next_integer_partition(&mut parts, len)?;
    put(o, 0, u64::from(next.is_some()))?;
    put(o, 1, word(next.unwrap_or(0)))?;
    put_list(o, 2, &parts)
}

fn least_rotation(i: &[u64], o: &mut [u64]) -> Res {
    put(o, 0, word(rc::least_rotation(i)))
}

fn next_necklace(i: &[u64], o: &mut [u64]) -> Res {
    let k = size(i, 0, "k")?;
    let mut items = indices(tail(i, 1), "items")?;
    put(o, 0, u64::from(rc::next_necklace(k, &mut items)?))?;
    put_list(o, 1, &items)
}

fn necklace_count(i: &[u64], o: &mut [u64]) -> Res {
    put_big(
        o,
        0,
        rc::necklace_count(size(i, 0, "n")?, size(i, 1, "k")?)?,
    )
}

fn bracelet_count(i: &[u64], o: &mut [u64]) -> Res {
    put_big(
        o,
        0,
        rc::bracelet_count(size(i, 0, "n")?, size(i, 1, "k")?)?,
    )
}

fn prufer_encode(i: &[u64], o: &mut [u64]) -> Res {
    let n = size(i, 0, "n")?;
    let edges = indices(tail(i, 1), "edges")?;
    let mut work = vec![0; n.min(edges.len().saturating_add(2))];
    let mut v = vec![0; o.len()];
    rc::prufer_encode(n, &edges, &mut work, &mut v)?;
    put_list(o, 0, &v)
}

fn prufer_decode(i: &[u64], o: &mut [u64]) -> Res {
    let code = indices(i, "code")?;
    let mut work = vec![0; code.len() + 2];
    let mut v = vec![0; o.len()];
    rc::prufer_decode(&code, &mut work, &mut v)?;
    put_list(o, 0, &v)
}

/// The functions by number. The JavaScript module has the same order.
const TABLE: [Op; 24] = [
    permutation_rank,
    permutation_unrank,
    next_permutation,
    inverse,
    compose,
    inversions,
    is_even,
    cycle_type,
    order,
    combination_rank,
    combination_unrank,
    next_combination,
    gray_encode,
    gray_decode,
    set_partition_rank,
    set_partition_unrank,
    next_set_partition,
    next_integer_partition,
    least_rotation,
    next_necklace,
    necklace_count,
    bracelet_count,
    prufer_encode,
    prufer_decode,
];

fn describe(f: &Fail) -> (i32, String) {
    match f {
        Fail::Lib(Error::InvalidInput { name, reason }) | Fail::Bad(name, reason) => {
            (1, format!("invalid_input\t{name}\t{reason}"))
        }
        Fail::Lib(Error::Length {
            name,
            expected,
            found,
        }) => (
            2,
            format!("length\t{name}\tlength {found}, expected {expected}"),
        ),
        Fail::Lib(Error::Overflow { function }) => {
            (3, format!("overflow\t{function}\tthe value does not fit"))
        }
        Fail::Lib(_) => (4, "internal\t\tinternal error".to_string()),
    }
}

/// Runs function `id` on the reserved buffer. Returns 0 or the error kind.
fn call(id: usize, in_len: usize, out_len: usize) -> i32 {
    let Some(op) = TABLE.get(id) else {
        *lock(&FAILURE) = "invalid_input\tid\tunknown function number".to_string();
        return 1;
    };
    let mut buffer = lock(&BUFFER);
    let Some(end) = in_len.checked_add(out_len).filter(|&e| e <= buffer.len()) else {
        *lock(&FAILURE) = "length\tbuffer\tthe buffer is too short".to_string();
        return 2;
    };
    let (inp, rest) = buffer.split_at_mut(in_len);
    let out = rest.get_mut(..end - in_len).unwrap_or_default();
    match op(inp, out) {
        Ok(()) => 0,
        Err(f) => {
            let (status, text) = describe(&f);
            *lock(&FAILURE) = text;
            status
        }
    }
}

/// Makes a zeroed buffer of `words` words and returns its address.
#[unsafe(no_mangle)]
pub extern "C" fn rmc_reserve(words: u32) -> u32 {
    let mut buffer = lock(&BUFFER);
    *buffer = vec![0; usize::try_from(words).unwrap_or(0)];
    lock(&FAILURE).clear();
    address(buffer.as_ptr().cast())
}

/// Runs function number `id`. Returns 0 or the error kind.
#[unsafe(no_mangle)]
pub extern "C" fn rmc_call(id: u32, in_len: u32, out_len: u32) -> i32 {
    call(
        usize::try_from(id).unwrap_or(usize::MAX),
        usize::try_from(in_len).unwrap_or(usize::MAX),
        usize::try_from(out_len).unwrap_or(usize::MAX),
    )
}

/// The address of the text of the last error.
#[unsafe(no_mangle)]
pub extern "C" fn rmc_error_ptr() -> u32 {
    address(lock(&FAILURE).as_ptr())
}

/// The length in bytes of the text of the last error.
#[unsafe(no_mangle)]
pub extern "C" fn rmc_error_len() -> u32 {
    u32::try_from(lock(&FAILURE).len()).unwrap_or(0)
}

/// Gives the buffer and the error text back.
#[unsafe(no_mangle)]
pub extern "C" fn rmc_release() {
    *lock(&BUFFER) = Vec::new();
    *lock(&FAILURE) = String::new();
}

#[cfg(test)]
mod tests {
    use super::*;

    #[cfg(test)]
    fn fill(words: &[u64]) {
        let mut b = lock(&BUFFER);
        for (slot, &w) in b.iter_mut().zip(words) {
            *slot = w;
        }
    }

    #[test]
    fn a_call_gives_the_rank_and_an_error_names_the_argument() {
        let _ = rmc_reserve(8);
        fill(&[1, 0, 2]);
        assert_eq!(rmc_call(0, 3, 2), 0);
        assert_eq!(lock(&BUFFER).get(3).copied(), Some(2));
        fill(&[1, 1, 2]);
        assert_eq!(rmc_call(0, 3, 2), 1);
        assert!(lock(&FAILURE).starts_with("invalid_input\tpermutation\t"));
        rmc_release();
        assert_eq!(rmc_error_len(), 0);
    }
}
