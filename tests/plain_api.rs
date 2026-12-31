//! The plain calls and their results do not change: `tests/data/plain_api.tsv` has each call and its result.
//! The crate has whole numbers only, so each result is exact on each processor. The gate runs this test on
//! each processor that it uses. After a wanted change run it with `WRITE_PINS=1`.
//! The names of the C header: `permutation_rank` is `rank`, `permutation_unrank` is `unrank`.

use core::fmt::Debug;
use ricemath_combinatorics::permutation::{next_permutation, rank, unrank};
use ricemath_combinatorics::*;
use std::collections::BTreeMap;

/// The call as text, and its result. A buffer that the call fills is a part of the result.
macro_rules! pins {
    ($($call:expr;)+) => { [$((stringify!($call), text(&$call))),+] };
}

#[cfg(test)]
fn text(value: &impl Debug) -> String {
    format!("{value:?}")
}

/// Runs a call that fills `out`, and returns both.
#[cfg(test)]
fn with<T: Clone, R>(out: &[T], call: impl FnOnce(&mut [T]) -> R) -> (R, Vec<T>) {
    let mut out = out.to_vec();
    (call(&mut out), out)
}

#[cfg(test)]
fn table(text: &str) -> BTreeMap<String, String> {
    text.lines()
        .filter_map(|line| line.split_once('\t'))
        .map(|(call, result)| (call.to_string(), result.to_string()))
        .collect()
}

/// The calls of `old` that are absent or have another result in `new`. A new call is not a change.
#[cfg(test)]
fn changes(old: &str, new: &str) -> Vec<String> {
    let new = table(new);
    table(old)
        .into_iter()
        .filter(|(call, result)| new.get(call) != Some(result))
        .map(|(call, result)| format!("{call}: was {result}, is {:?}", new.get(&call)))
        .collect()
}

#[cfg(test)]
fn permutation_calls() -> Vec<(&'static str, String)> {
    pins! {
        rank(&[3, 0, 4, 1, 2]);
        rank(&[0]);
        rank(&[]);
        rank(&[1, 1]);
        with(&[9; 5], |out| unrank(37, out));
        with(&[9; 5], |out| unrank(120, out));
        with(&[9; 20], |out| unrank(2_432_902_008_176_639_999, out));
        with(&[0; 3], next_permutation);
        with(&[2, 1, 0], next_permutation);
        with(&[1, 3, 3, 2], next_permutation);
        with(&[9; 5], |out| inverse(&[3, 0, 4, 1, 2], out));
        with(&[9; 5], |out| inverse(&[3, 0, 4, 1, 1], out));
        with(&[9; 4], |out| compose(&[1, 2, 3, 0], &[3, 2, 0, 1], out));
        inversions(&[3, 0, 4, 1, 2]);
        inversions(&[4, 3, 2, 1, 0]);
        is_even(&[3, 0, 4, 1, 2]);
        is_even(&[1, 0]);
        with(&[9; 8], |out| cycle_type(&[1, 0, 3, 4, 2, 5, 7, 6], out));
        order(&[1, 0, 3, 4, 2, 5, 7, 6]);
        order(&[1, 2, 0, 4, 5, 6, 7, 8, 9, 3, 11, 12, 13, 14, 15, 10]);
        order(&[]);
    }
    .to_vec()
}

#[cfg(test)]
fn other_calls() -> Vec<(&'static str, String)> {
    pins! {
        combination_rank(9, &[1, 4, 7]);
        combination_rank(70, &[3, 17, 30, 31, 55, 69]);
        combination_rank(5, &[4, 1]);
        with(&[9; 3], |out| combination_unrank(9, 41, out));
        with(&[9; 6], |out| combination_unrank(70, 131_000_007, out));
        with(&[9; 3], |out| combination_unrank(9, 84, out));
        with(&[1, 4, 7], |out| next_combination(9, out));
        with(&[6, 7, 8], |out| next_combination(9, out));
        gray_encode(0xDEAD_BEEF_1234_5678);
        gray_decode(0xDEAD_BEEF_1234_5678);
        gray_decode(u64::MAX);
        set_partition_rank(&[0, 1, 0, 2, 1, 3]);
        set_partition_rank(&[0, 2, 1]);
        with(&[9; 6], |out| set_partition_unrank(150, out));
        with(&[9; 6], |out| set_partition_unrank(203, out));
        with(&[0, 1, 0, 2, 1, 3], next_set_partition);
        with(&[0, 1, 2, 3], next_set_partition);
        with(&[7, 0, 0, 0, 0, 0, 0], |out| next_integer_partition(out, 1));
        with(&[4, 3, 2, 1, 1, 0, 0, 0, 0, 0, 0], |out| next_integer_partition(out, 5));
        with(&[1, 1, 1], |out| next_integer_partition(out, 3));
        with(&[1, 2, 1], |out| next_integer_partition(out, 3));
        least_rotation(&[2, 3, 1, 2, 3, 1, 2]);
        least_rotation(&['c', 'a', 'b', 'a']);
        with(&[0, 1, 1, 2, 0, 2], |out| next_necklace(3, out));
        with(&[0, 2, 2, 2], |out| next_necklace(3, out));
        with(&[1, 0], |out| next_necklace(3, out));
        necklace_count(12, 4);
        necklace_count(30, 3);
        necklace_count(0, 3);
        bracelet_count(12, 4);
        bracelet_count(31, 5);
        bracelet_count(200, 200);
        with(&[9; 4], |out| prufer_encode(6, &[0, 1, 1, 2, 2, 3, 3, 4, 3, 5], &mut [0; 12], out));
        with(&[9; 6], |out| prufer_decode(&[3, 3, 3, 4], &mut [0; 12], out));
        with(&[9; 4], |out| prufer_decode(&[3, 9], &mut [0; 12], out));
    }
    .to_vec()
}

#[cfg(test)]
fn calls() -> String {
    let mut out = String::new();
    for (call, result) in [permutation_calls(), other_calls()].concat() {
        let call: Vec<&str> = call.split_whitespace().collect();
        out += &(call.join(" ") + "\t" + &result + "\n");
    }
    out
}

#[test]
fn the_plain_calls_and_their_bits_are_unchanged() {
    let root =
        std::env::var("CARGO_MANIFEST_DIR").unwrap_or_else(|_| env!("CARGO_MANIFEST_DIR").into());
    let path = format!("{root}/tests/data/plain_api.tsv");
    if std::env::var_os("WRITE_PINS").is_some() {
        std::fs::write(&path, calls()).unwrap();
    }
    let changed = changes(&std::fs::read_to_string(&path).unwrap(), &calls());
    assert!(changed.is_empty(), "{}", changed.join("\n"));
}

#[test]
fn a_changed_or_absent_call_is_named() {
    assert_eq!(changes("f(1)\t2\n", "f(1)\t2\ng(1)\t3\n"), [""; 0]);
    for new in ["f(1)\t3\n", ""] {
        assert!(changes("f(1)\t2\n", new)[0].starts_with("f(1): was 2"));
    }
}
