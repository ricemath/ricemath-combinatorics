//! Necklace fixtures, rotation minima, enumeration and input rules.
#[cfg(test)]
mod common;

use ricemath_combinatorics::{
    Error, bracelet_count, least_rotation, necklace_count, next_necklace,
};

#[test]
fn replay_every_fixture() {
    for row in common::rows("least_rotation") {
        let items: Vec<usize> = common::list(row.args[0]);
        assert_eq!(least_rotation(&items), row.value.parse::<usize>().unwrap());
    }
    let necklace: fn(usize, usize) -> Result<u128, Error> = necklace_count;
    for (name, count) in [
        ("necklace_count", necklace),
        ("bracelet_count", bracelet_count),
    ] {
        for row in common::rows(name) {
            assert_eq!(
                count(row.args[0].parse().unwrap(), row.args[1].parse().unwrap()),
                Ok(row.value.parse().unwrap())
            );
        }
    }
    for row in common::rows("necklaces") {
        let n = row.args[0].parse().unwrap();
        let k = row.args[1].parse().unwrap();
        let expected: Vec<Vec<usize>> = row.value.split('|').map(common::list).collect();
        assert_eq!(enumerate(n, k), expected);
    }
}

#[cfg(test)]
fn enumerate(n: usize, k: usize) -> Vec<Vec<usize>> {
    let mut items = vec![0; n];
    let mut result = vec![items.clone()];
    while next_necklace(k, &mut items).unwrap() {
        result.push(items.clone());
    }
    assert_eq!(items, vec![0; n]);
    result
}

#[test]
fn rotations_and_counts_match_exhaustive_words() {
    for (n, k) in [(0_usize, 2_usize), (6, 2), (8, 2), (9, 2), (6, 4)] {
        let mut necklaces = std::collections::BTreeSet::new();
        let mut bracelets = std::collections::BTreeSet::new();
        for number in 0..k.pow(u32::try_from(n).unwrap()) {
            let mut digits = number;
            let mut word = vec![0; n];
            for slot in &mut word {
                *slot = digits % k;
                digits /= k;
            }
            let best = (0..n)
                .min_by_key(|&i| {
                    (
                        word[i..]
                            .iter()
                            .chain(&word[..i])
                            .copied()
                            .collect::<Vec<_>>(),
                        i,
                    )
                })
                .unwrap_or(0);
            assert_eq!(least_rotation(&word), best);
            word.rotate_left(best);
            necklaces.insert(word.clone());
            let mut reverse: Vec<_> = word.iter().rev().copied().collect();
            let start = least_rotation(&reverse);
            reverse.rotate_left(start);
            bracelets.insert(word.min(reverse));
        }
        assert_eq!(
            enumerate(n, k),
            necklaces.iter().cloned().collect::<Vec<_>>()
        );
        assert_eq!(necklace_count(n, k), Ok(necklaces.len() as u128));
        assert_eq!(bracelet_count(n, k), Ok(bracelets.len() as u128));
    }
}

#[test]
fn invalid_inputs_and_count_boundaries() {
    for mut items in [vec![0, 2], vec![1, 0], vec![usize::MAX]] {
        let before = items.clone();
        assert!(matches!(
            next_necklace(2, &mut items),
            Err(Error::InvalidInput { name: "items", .. })
        ));
        assert_eq!(items, before);
    }
    assert!(matches!(
        next_necklace(0, &mut []),
        Err(Error::InvalidInput { name: "k", .. })
    ));
}

#[test]
fn count_boundaries() {
    for count in [necklace_count, bracelet_count] {
        assert!(matches!(
            count(1, 0),
            Err(Error::InvalidInput { name: "k", .. })
        ));
        assert_eq!(count(0, 2), Ok(1));
        assert_eq!(count(usize::MAX, 1), Ok(1));
        assert!(count(128, 2).is_ok());
        assert!(count(134, 2).is_ok());
        assert!(matches!(count(256, 2), Err(Error::Overflow { .. })));
        assert!(matches!(
            count(usize::MAX, usize::MAX),
            Err(Error::Overflow { .. })
        ));
        assert_eq!(count(1, usize::MAX), Ok(usize::MAX as u128));
    }
}

#[test]
fn empty_and_long_periodic_rotations() {
    let word = vec![7; 100_000];
    assert_eq!(least_rotation(&word), 0);
    assert_eq!(least_rotation::<usize>(&[]), 0);
}
