//! Partition fixtures, inverse ranks, successor order and input rules.

#[cfg(test)]
mod common;

use ricemath_combinatorics::Error;
use ricemath_combinatorics::{
    next_integer_partition, next_set_partition, set_partition_rank, set_partition_unrank,
};

#[test]
fn set_partitions_replay_every_fixture() {
    for row in common::rows("set_partition_rank") {
        let growth: Vec<usize> = common::list(row.args[0]);
        let rank: u128 = row.value.parse().unwrap();
        assert_eq!(set_partition_rank(&growth), Ok(rank));
        let mut out = vec![usize::MAX; growth.len()];
        set_partition_unrank(rank, &mut out).unwrap();
        assert_eq!(out, growth);
    }
}

#[test]
fn integer_partitions_replay_every_fixture() {
    for row in common::rows("integer_partitions") {
        let n: usize = row.args[0].parse().unwrap();
        let expected: Vec<Vec<usize>> = row.value.split('|').map(common::list).collect();
        let mut parts = vec![0; n];
        parts[0] = n;
        let mut len = 1;
        for (i, partition) in expected.iter().enumerate() {
            assert_eq!(&parts[..len], partition);
            let next = next_integer_partition(&mut parts, len).unwrap();
            if i + 1 == expected.len() {
                assert_eq!(next, None);
            } else {
                len = next.unwrap();
            }
        }
    }
}

#[test]
fn next_visits_ranks_and_unrank_recovers_each_string() {
    for n in 0..=8 {
        let mut growth = vec![0; n];
        let mut rank = 0;
        loop {
            assert_eq!(set_partition_rank(&growth), Ok(rank));
            let mut out = vec![usize::MAX; n];
            set_partition_unrank(rank, &mut out).unwrap();
            assert_eq!(out, growth);
            rank += 1;
            if !next_set_partition(&mut growth) {
                break;
            }
        }
        assert_eq!(growth, vec![0; n]);
        assert!(matches!(
            set_partition_unrank(rank, &mut growth),
            Err(Error::InvalidInput { name: "rank", .. })
        ));
    }
}

#[test]
fn ranks_at_the_length_limit() {
    for n in 9..=25 {
        let last: Vec<usize> = (0..n).collect();
        let last_rank = set_partition_rank(&last).unwrap();
        for rank in [0, 1, last_rank / 2, last_rank - 1, last_rank] {
            let mut out = vec![usize::MAX; n];
            set_partition_unrank(rank, &mut out).unwrap();
            assert_eq!(set_partition_rank(&out), Ok(rank));
            if rank < last_rank {
                assert!(next_set_partition(&mut out));
                assert_eq!(set_partition_rank(&out), Ok(rank + 1));
            }
        }
        let mut out = vec![usize::MAX; n];
        assert!(matches!(
            set_partition_unrank(last_rank + 1, &mut out),
            Err(Error::InvalidInput { name: "rank", .. })
        ));
        assert_eq!(out, vec![usize::MAX; n]);
    }
}

#[test]
fn integer_successors_preserve_sum_and_descend() {
    for n in [0, 10, 11, 12, 16] {
        let mut parts = vec![0; n];
        let mut len = usize::from(n != 0);
        if n != 0 {
            parts[0] = n;
        }
        loop {
            let before = parts[..len].to_vec();
            let Some(next_len) = next_integer_partition(&mut parts, len).unwrap() else {
                assert!(parts[..len].iter().all(|&p| p == 1));
                break;
            };
            len = next_len;
            assert_eq!(parts[..len].iter().sum::<usize>(), n);
            assert!(parts[..len].windows(2).all(|w| w[0] >= w[1]));
            assert!(parts[..len].iter().all(|&p| p > 0));
            assert!(parts[..len] < before[..]);
        }
    }
}

#[test]
fn bad_growth_and_ranks_name_the_argument() {
    for mut growth in [
        vec![1],
        vec![0, 2],
        vec![0, 1, 3],
        vec![0, usize::MAX],
        vec![0; 26],
    ] {
        assert!(matches!(
            set_partition_rank(&growth),
            Err(Error::InvalidInput { name: "growth", .. })
        ));
        let before = growth.clone();
        assert!(!next_set_partition(&mut growth));
        assert_eq!(growth, before);
    }
    let mut out = [7; 26];
    assert!(matches!(
        set_partition_unrank(0, &mut out),
        Err(Error::InvalidInput { name: "out", .. })
    ));
    assert_eq!(out, [7; 26]);
    for rank in [1, u128::MAX] {
        assert!(matches!(
            set_partition_unrank(rank, &mut []),
            Err(Error::InvalidInput { name: "rank", .. })
        ));
    }
}

#[test]
fn integer_input_rules_and_short_buffers_leave_inputs_unchanged() {
    for mut parts in [vec![0], vec![1, 2], vec![2, 0], vec![usize::MAX, 0]] {
        let before = parts.clone();
        let len = parts.len();
        assert!(matches!(
            next_integer_partition(&mut parts, len),
            Err(Error::InvalidInput { name: "parts", .. })
        ));
        assert_eq!(parts, before);
    }
    let mut parts = [3];
    assert!(matches!(
        next_integer_partition(&mut parts, 2),
        Err(Error::Length { name: "parts", .. })
    ));
    assert!(matches!(
        next_integer_partition(&mut parts, usize::MAX),
        Err(Error::Length { name: "parts", .. })
    ));
    assert!(matches!(
        next_integer_partition(&mut parts, 1),
        Err(Error::Length {
            name: "parts",
            expected: 2,
            found: 1
        })
    ));
    assert_eq!(parts, [3]);
    let mut parts = [usize::MAX, 9];
    assert_eq!(next_integer_partition(&mut parts, 1), Ok(Some(2)));
    assert_eq!(parts, [usize::MAX - 1, 1]);
    let mut parts = [1, 1, 9];
    assert_eq!(next_integer_partition(&mut parts, 2), Ok(None));
    assert_eq!(parts, [1, 1, 9]);
}
