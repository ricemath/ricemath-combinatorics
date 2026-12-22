//! Subsets and the Gray code against the fixtures, and properties.

#[cfg(test)]
mod common;

use ricemath_combinatorics::Error;
use ricemath_combinatorics::combination::{combination_rank, combination_unrank, next_combination};
use ricemath_combinatorics::gray::{gray_decode, gray_encode};

#[test]
fn rank_and_unrank_replay_the_fixtures() {
    let rows = common::rows("combination_rank");
    assert!(rows.len() > 100);
    for r in rows {
        let n: usize = r.args[0].parse().unwrap();
        let items: Vec<usize> = common::list(r.args[1]);
        let place: u128 = r.value.parse().unwrap();
        assert_eq!(combination_rank(n, &items), Ok(place), "{n} {items:?}");
        let mut out = vec![0; items.len()];
        combination_unrank(n, place, &mut out).unwrap();
        assert_eq!(out, items);
    }
}

#[test]
fn gray_replays_the_fixtures() {
    let rows = common::rows("gray_encode");
    assert!(rows.len() > 60);
    for r in rows {
        let v: u64 = r.args[0].parse().unwrap();
        let g: u64 = r.value.parse().unwrap();
        assert_eq!(gray_encode(v), g);
        assert_eq!(gray_decode(g), v);
    }
}

#[test]
fn gray_neighbours_differ_in_one_bit() {
    for v in (0..5000_u64).chain([u64::MAX - 1, (1 << 63) - 1]) {
        assert_eq!((gray_encode(v) ^ gray_encode(v + 1)).count_ones(), 1);
        assert_eq!(gray_decode(gray_encode(v)), v);
    }
}

#[test]
fn next_visits_the_ranks_in_order() {
    for n in 0..=11_usize {
        for k in 0..=n {
            let mut items: Vec<usize> = (0..k).collect();
            let mut place = 0_u128;
            loop {
                assert_eq!(combination_rank(n, &items), Ok(place));
                let mut out = vec![0; k];
                combination_unrank(n, place, &mut out).unwrap();
                assert_eq!(out, items);
                place += 1;
                if !next_combination(n, &mut items) {
                    break;
                }
            }
            assert_eq!(items, (0..k).collect::<Vec<_>>());
        }
    }
}

#[test]
fn large_sizes() {
    let items: Vec<usize> = (900..1000).collect();
    assert!(matches!(
        combination_rank(1000, &items),
        Err(Error::Overflow { .. })
    ));
    let items: Vec<usize> = (990..1000).collect();
    let place = combination_rank(1000, &items).unwrap();
    let mut out = [0; 10];
    combination_unrank(1000, place, &mut out).unwrap();
    assert_eq!(out.to_vec(), items);
    assert_eq!(combination_rank(1000, &[]), Ok(0));
}

#[test]
fn input_rules() {
    for (n, items) in [(3, vec![1, 1]), (3, vec![2, 1]), (3, vec![3]), (0, vec![0])] {
        assert!(matches!(
            combination_rank(n, &items),
            Err(Error::InvalidInput { name: "items", .. })
        ));
    }
    let mut out = [7; 2];
    assert!(matches!(
        combination_unrank(4, 6, &mut out),
        Err(Error::InvalidInput { name: "rank", .. })
    ));
    assert!(matches!(
        combination_unrank(1, 0, &mut out),
        Err(Error::InvalidInput { name: "out", .. })
    ));
    assert_eq!(out, [7, 7]);
    let mut bad = [1, 1];
    assert!(!next_combination(3, &mut bad));
    assert_eq!(bad, [1, 1]);
    assert!(!next_combination(0, &mut []));
}
