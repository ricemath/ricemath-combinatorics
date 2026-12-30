//! Edge inputs: 0, 1, 2, the largest whole numbers and wrong lengths in each argument of each plain function.
//! The result is an error or a value, never a panic. The message of an error is not empty.
//! This crate has no floating-point argument: there is no NaN, no infinity and no -0.0, so there is no second
//! form of `run` for a function that permits NaN.
//! The names of the C header: `permutation_rank` is `rank`, `permutation_unrank` is `unrank`.

use core::fmt::{Debug, Display};
use core::panic::AssertUnwindSafe;
use ricemath_combinatorics::permutation::{next_permutation, rank, unrank};
use ricemath_combinatorics::*;
use std::panic::catch_unwind;

const SPECIAL: [u128; 9] = [
    0,
    1,
    2,
    3,
    u64::MAX as u128,
    u128::MAX,
    u128::MAX - 1,
    i64::MAX as u128,
    1 << 64,
];

/// A list element or a size from a special value.
#[cfg(test)]
fn size(x: u128) -> usize {
    usize::try_from(x).unwrap_or(usize::MAX)
}

/// Runs the call; a panic gives the name of the function. An error has a message.
#[cfg(test)]
fn run<R: Debug, E: Display>(name: &str, a: &[u128], call: impl FnOnce() -> Result<R, E>) {
    let result = catch_unwind(AssertUnwindSafe(call));
    let result = result.unwrap_or_else(|_| panic!("panic in {name}{a:?}"));
    if let Err(error) = result {
        assert!(!error.to_string().is_empty(), "{name}{a:?}: empty message");
    }
}

/// Puts each special value in each argument, alone and in two arguments at the same time.
#[cfg(test)]
fn sweep<const N: usize, R: Debug, E: Display + Debug>(
    name: &str,
    good: [u128; N],
    call: impl Fn([u128; N]) -> Result<R, E>,
) {
    assert!(call(good).is_ok(), "{name}: the good input fails");
    for i in 0..N {
        for j in i..N {
            for x in SPECIAL {
                for y in SPECIAL {
                    let mut a = good;
                    a[j] = y;
                    a[i] = x;
                    run(name, &a, || call(a));
                }
            }
        }
    }
}

macro_rules! sweeps {
    ($($name:ident($($a:ident = $good:expr),+) => $call:expr;)+) => {
        $(sweep(stringify!($name), [$($good),+], |[$($a),+]| $call);)+
    };
}

/// A call that returns a plain value cannot fail: it must not panic.
#[cfg(test)]
fn plain<const N: usize, R: Debug>(name: &str, good: [u128; N], call: impl Fn([u128; N]) -> R) {
    sweep(name, good, |a| Ok::<R, String>(call(a)));
}

#[test]
fn permutations() {
    sweeps! {
        // name(argument = good value, ...) => call;
        permutation_rank(a = 0, b = 1, c = 2) => rank(&[size(a), size(b), size(c)]);
        rank(a = 0, b = 1, c = 2) => rank(&[size(a), size(b), size(c)]);
        permutation_unrank(r = 3, n = 3) => {
            let mut out = vec![0; size(n).min(8)];
            unrank(r, &mut out).map(|()| out)
        };
        unrank(r = 3, n = 3) => {
            let mut out = vec![0; size(n).min(8)];
            unrank(r, &mut out).map(|()| out)
        };
        inverse(a = 1, b = 2, c = 0) => {
            let mut out = [0; 3];
            inverse(&[size(a), size(b), size(c)], &mut out).map(|()| out)
        };
        compose(a = 1, b = 2, c = 0, d = 2) => {
            let mut out = [0; 3];
            compose(&[size(a), size(b), size(c)], &[size(d), size(a), size(c)], &mut out).map(|()| out)
        };
        inversions(a = 2, b = 0, c = 1) => inversions(&[size(a), size(b), size(c)]);
        is_even(a = 2, b = 0, c = 1) => is_even(&[size(a), size(b), size(c)]);
        cycle_type(a = 1, b = 0, c = 2) => {
            let mut out = [0; 3];
            cycle_type(&[size(a), size(b), size(c)], &mut out).map(|k| (k, out))
        };
        order(a = 1, b = 0, c = 2) => order(&[size(a), size(b), size(c)]);
    }
    plain("next_permutation", [3, 1, 2], |[a, b, c]| {
        next_permutation(&mut [size(a), size(b), size(c)])
    });
}

#[test]
fn combinations() {
    sweeps! {
        combination_rank(n = 6, a = 1, b = 3) => combination_rank(size(n), &[size(a), size(b)]);
        combination_unrank(n = 6, r = 7, k = 2) => {
            let mut out = vec![0; size(k).min(8)];
            combination_unrank(size(n), r, &mut out).map(|()| out)
        };
    }
    plain("next_combination", [6, 1, 3], |[n, a, b]| {
        next_combination(size(n), &mut [size(a), size(b)])
    });
}

#[test]
fn gray_codes() {
    plain("gray_encode", [5], |[x]| {
        gray_encode(u64::try_from(x).unwrap_or(u64::MAX))
    });
    plain("gray_decode", [5], |[x]| {
        gray_decode(u64::try_from(x).unwrap_or(u64::MAX))
    });
}

#[test]
fn partitions() {
    sweeps! {
        set_partition_rank(a = 0, b = 1, c = 1) => set_partition_rank(&[size(a), size(b), size(c)]);
        set_partition_unrank(r = 3, n = 3) => {
            let mut out = vec![0; size(n).min(8)];
            set_partition_unrank(r, &mut out).map(|()| out)
        };
        next_integer_partition(a = 2, b = 1, len = 2) => {
            let mut parts = [size(a), size(b), 0, 0];
            next_integer_partition(&mut parts, size(len)).map(|x| (x, parts))
        };
    }
    plain("next_set_partition", [0, 1, 1], |[a, b, c]| {
        next_set_partition(&mut [size(a), size(b), size(c)])
    });
}

#[test]
fn necklaces() {
    plain("least_rotation", [1, 0, 2], |[a, b, c]| {
        least_rotation(&[size(a), size(b), size(c)])
    });
    sweeps! {
        next_necklace(k = 3, a = 0, b = 1) => {
            let mut items = [size(a), size(b)];
            next_necklace(size(k), &mut items).map(|x| (x, items))
        };
        necklace_count(n = 6, k = 3) => necklace_count(size(n).min(1 << 20), size(k));
        bracelet_count(n = 6, k = 3) => bracelet_count(size(n).min(1 << 20), size(k));
    }
}

#[test]
fn trees() {
    sweeps! {
        prufer_encode(n = 4, a = 0, b = 1, c = 1) => {
            let (mut work, mut out) = ([0; 8], [0; 2]);
            prufer_encode(size(n), &[size(a), size(b), size(c), 2, 1, 3], &mut work, &mut out).map(|()| out)
        };
        prufer_decode(a = 1, b = 1) => {
            let (mut work, mut out) = ([0; 8], [0; 6]);
            prufer_decode(&[size(a), size(b)], &mut work, &mut out).map(|()| out)
        };
    }
}

#[test]
fn empty_lists_and_wrong_lengths_give_errors() {
    let mut out = [0_usize; 4];
    assert!(rank(&[]).is_ok());
    assert!(inverse(&[0, 1, 2], &mut out[..2]).is_err());
    assert!(compose(&[0, 1], &[0, 1, 2], &mut out).is_err());
    assert!(cycle_type(&[0, 1, 2], &mut out[..1]).is_err());
    assert!(next_integer_partition(&mut [1, 1], 3).is_err());
    assert!(prufer_decode(&[], &mut [], &mut []).is_err());
    assert!(prufer_encode(4, &[], &mut out, &mut [0; 4]).is_err());
    assert!(combination_unrank(4, 0, &mut []).is_ok());
    for list in [&[][..], &[0][..], &[0, 1, 2, 3, 4][..]] {
        let _ = (
            inversions(list),
            is_even(list),
            order(list),
            set_partition_rank(list),
        );
        let _ = (combination_rank(4, list), necklace_count(list.len(), 2));
        let _ = (
            least_rotation(list),
            next_combination(5, &mut list.to_vec()),
        );
    }
}
