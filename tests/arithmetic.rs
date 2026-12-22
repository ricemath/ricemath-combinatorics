//! Permutation arithmetic against fixtures and algebraic properties.

#[cfg(test)]
mod common;

use ricemath_combinatorics::Error;
use ricemath_combinatorics::arithmetic::{
    compose, cycle_type, inverse, inversions, is_even, order,
};

#[test]
fn replay_arithmetic_fixtures() {
    for name in ["inverse", "compose", "cycle_type", "inversions", "order"] {
        for row in common::rows(name) {
            let p: Vec<usize> = common::list(row.args[0]);
            let mut out = vec![usize::MAX; p.len() + 2];
            match name {
                "inverse" => {
                    inverse(&p, &mut out).unwrap();
                    assert_eq!(&out[..p.len()], common::list::<usize>(row.value));
                    assert_eq!(&out[p.len()..], &[usize::MAX; 2]);
                }
                "compose" => {
                    let q = common::list(row.args[1]);
                    compose(&p, &q, &mut out).unwrap();
                    assert_eq!(&out[..p.len()], common::list::<usize>(row.value));
                    assert_eq!(&out[p.len()..], &[usize::MAX; 2]);
                }
                "cycle_type" => {
                    let count = cycle_type(&p, &mut out).unwrap();
                    assert_eq!(&out[..count], common::list::<usize>(row.value));
                    assert!(out[count..].iter().all(|&v| v == usize::MAX));
                }
                "inversions" => {
                    let expected: u64 = row.value.parse().unwrap();
                    assert_eq!(inversions(&p), Ok(expected));
                    assert_eq!(is_even(&p), Ok(expected % 2 == 0));
                }
                "order" => assert_eq!(order(&p), Ok(row.value.parse().unwrap())),
                _ => unreachable!(),
            }
        }
    }
}

#[test]
fn inverse_composes_to_identity_beyond_fixture_sizes() {
    for n in [0, 5, 6, 11, 35, 64, 127] {
        let identity: Vec<usize> = (0..n).collect();
        let mut p = identity.clone();
        for round in 0..n.max(1) {
            if n > 0 {
                p.swap(round % n, (round * 17 + 3) % n);
            }
            let mut inv = vec![0; n];
            let mut out = vec![0; n];
            inverse(&p, &mut inv).unwrap();
            compose(&p, &inv, &mut out).unwrap();
            assert_eq!(out, identity);
            compose(&inv, &p, &mut out).unwrap();
            assert_eq!(out, identity);
            assert_eq!(inversions(&p), inversions(&inv));
            let mut lengths = vec![0; n];
            let count = cycle_type(&p, &mut lengths).unwrap();
            assert_eq!(lengths[..count].iter().sum::<usize>(), n);
            assert!(lengths[..count].windows(2).all(|v| v[0] >= v[1]));
            assert_eq!(is_even(&p), Ok((n - count) % 2 == 0));
            let period = order(&p).unwrap();
            assert!(period > 0);
            assert!(lengths[..count].iter().all(|&v| period % v as u128 == 0));
        }
    }
}

#[cfg(test)]
fn assert_argument<T: core::fmt::Debug>(result: Result<T, Error>, expected: &str) {
    match result.unwrap_err() {
        Error::InvalidInput { name, reason } => {
            assert_eq!(name, expected);
            assert!(!reason.is_empty());
        }
        Error::Length { name, .. } => assert_eq!(name, expected),
        other => panic!("unexpected error: {other:?}"),
    }
}

#[test]
fn invalid_inputs_name_arguments_and_preserve_output() {
    for n in 1_u32..=4 {
        let choices = n as usize + 2;
        for mut code in 0..choices.pow(n) {
            let p: Vec<usize> = (0..n)
                .map(|_| {
                    let value = code % choices;
                    code /= choices;
                    if value == choices - 1 {
                        usize::MAX
                    } else {
                        value
                    }
                })
                .collect();
            let valid =
                p.iter().all(|&v| v < p.len()) && (0..p.len()).all(|i| !p[..i].contains(&p[i]));
            let mut out = vec![usize::MAX; p.len()];
            let identity: Vec<_> = (0..p.len()).collect();
            if valid {
                assert!(inverse(&p, &mut out).is_ok());
                assert!(compose(&p, &p, &mut out).is_ok());
                assert!(cycle_type(&p, &mut out).is_ok());
                assert!(inversions(&p).is_ok());
                assert!(is_even(&p).is_ok());
                assert!(order(&p).is_ok());
            } else {
                assert_argument(inverse(&p, &mut out), "p");
                assert_argument(compose(&p, &identity, &mut out), "p");
                assert_argument(compose(&identity, &p, &mut out), "q");
                assert_argument(cycle_type(&p, &mut out), "p");
                assert_argument(inversions(&p), "p");
                assert_argument(is_even(&p), "p");
                assert_argument(order(&p), "p");
                assert!(out.iter().all(|&v| v == usize::MAX));
            }
        }
    }
}

#[test]
fn short_buffers_and_mismatched_permutations() {
    let p = [1, 2, 0];
    for len in 0..p.len() {
        let mut out = vec![usize::MAX; len];
        assert_argument(inverse(&p, &mut out), "out");
        assert_argument(compose(&p, &p, &mut out), "out");
        assert!(out.iter().all(|&v| v == usize::MAX));
    }
    let mut out = [usize::MAX; 3];
    assert_argument(compose(&p, &[0, 1], &mut out), "q");
    assert_argument(compose(&[0, 1], &p, &mut out), "q");
    assert_eq!(out, [usize::MAX; 3]);
    assert_argument(cycle_type(&[0, 1, 2], &mut out[..2]), "out");
    assert_eq!(out, [usize::MAX; 3]);
    assert_eq!(cycle_type(&p, &mut out[..1]), Ok(1));
    assert_eq!(out, [3, usize::MAX, usize::MAX]);
    assert_eq!(cycle_type(&[], &mut []), Ok(0));
    assert_eq!(inverse(&[], &mut []), Ok(()));
    assert_eq!(compose(&[], &[], &mut []), Ok(()));
    assert_eq!(inversions(&[]), Ok(0));
    assert_eq!(is_even(&[]), Ok(true));
    assert_eq!(order(&[]), Ok(1));
}

#[test]
fn order_checks_overflow_of_coprime_cycle_lengths() {
    let mut p = Vec::new();
    let mut expected = Some(1_u128);
    for length in (2..=131).filter(|&n| (2..n).all(|d| n % d != 0)) {
        let start = p.len();
        p.extend((0..length).map(|i| start + (i + 1) % length));
        expected = expected.and_then(|v| v.checked_mul(length as u128));
        match expected {
            Some(value) => assert_eq!(order(&p), Ok(value)),
            None => {
                assert_eq!(order(&p), Err(Error::Overflow { function: "order" }));
                return;
            }
        }
    }
    panic!("test did not reach overflow");
}
