//! The seed functions against the fixtures.

#[cfg(test)]
mod common;

use ricemath_combinatorics::permutation::{next_permutation, rank, unrank};

#[test]
fn rank_and_unrank_replay_the_fixtures() {
    let rows = common::rows("permutation_rank");
    assert!(rows.len() > 150);
    for r in rows {
        let p: Vec<usize> = common::list(r.args[0]);
        let place: u128 = r.value.parse().unwrap();
        assert_eq!(rank(&p), Ok(place), "{p:?}");
        let mut out = vec![0; p.len()];
        unrank(place, &mut out).unwrap();
        assert_eq!(out, p);
    }
}

#[test]
fn next_visits_each_arrangement_one_time() {
    for r in common::rows("next_permutation") {
        let mut items: Vec<u32> = common::list(r.args[0]);
        let all: Vec<Vec<u32>> = r.value.split('|').map(common::list).collect();
        for (i, expected) in all.iter().enumerate() {
            assert_eq!(&items, expected);
            assert_eq!(next_permutation(&mut items), i + 1 < all.len());
        }
        assert_eq!(items, all[0]);
    }
}

#[test]
fn input_rules() {
    assert!(rank(&[0, 0]).is_err());
    assert!(rank(&[1, 2]).is_err());
    assert!(rank(&(0..35).collect::<Vec<_>>()).is_err());
    assert!(unrank(6, &mut [0; 3]).is_err());
    assert!(unrank(0, &mut [0; 35]).is_err());
}
