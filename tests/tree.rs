//! Pruefer fixtures, edge round trips, and input rules.
#[cfg(test)]
mod common;

use ricemath_combinatorics::{Error, prufer_decode, prufer_encode};

#[cfg(test)]
fn edge_set(edges: &[usize]) -> Vec<(usize, usize)> {
    let mut result: Vec<_> = edges
        .chunks_exact(2)
        .map(|e| (e[0].min(e[1]), e[0].max(e[1])))
        .collect();
    result.sort_unstable();
    result
}

#[test]
fn replay_every_fixture() {
    for row in common::rows("prufer_encode") {
        let n = row.args[0].parse().unwrap();
        let edges = common::list(row.args[1]);
        let code: Vec<usize> = common::list(row.value);
        let mut work = vec![0; n];
        let mut out = vec![usize::MAX; n - 2];
        prufer_encode(n, &edges, &mut work, &mut out).unwrap();
        assert_eq!(out, code);
        let mut decoded = vec![0; 2 * (n - 1)];
        prufer_decode(&code, &mut work, &mut decoded).unwrap();
        assert_eq!(edge_set(&decoded), edge_set(&edges));
    }
}

#[test]
fn codes_and_edge_sets_round_trip_beyond_fixtures() {
    for n in [2_usize, 6, 7, 12, 33] {
        for seed in 0..50 {
            let code: Vec<_> = (0..n - 2).map(|i| (seed + i * i + i * seed) % n).collect();
            let mut work = vec![0; n + 1];
            let mut edges = vec![usize::MAX; 2 * (n - 1) + 2];
            prufer_decode(&code, &mut work, &mut edges).unwrap();
            assert_eq!(&edges[2 * (n - 1)..], &[usize::MAX; 2]);
            let original = edges[..2 * (n - 1)].to_vec();
            let mut encoded = vec![usize::MAX; n];
            edges.truncate(2 * (n - 1));
            edges.reverse();
            prufer_encode(n, &edges, &mut work, &mut encoded).unwrap();
            assert_eq!(&encoded[..n - 2], code);
            assert!(encoded[n - 2..].iter().all(|&x| x == usize::MAX));
            prufer_decode(&encoded[..n - 2], &mut work, &mut edges).unwrap();
            assert_eq!(edge_set(&edges), edge_set(&original));
        }
    }
}

#[test]
fn invalid_trees_codes_and_buffers_name_the_argument() {
    let mut work = [0; 5];
    let mut out = [99; 8];
    for edges in [
        &[0, 1, 1, 2, 2, 0, 3, 4][..],
        &[0, 1, 1, 0, 2, 3, 3, 4],
        &[0, 0, 0, 1, 1, 2, 2, 3],
        &[0, 1, 1, 2, 2, 3, 3, 5],
        &[0, 1, 1, 2, 2, 3, 3, usize::MAX],
    ] {
        assert!(matches!(
            prufer_encode(5, edges, &mut work, &mut out),
            Err(Error::InvalidInput { name: "edges", .. })
        ));
        assert_eq!(out, [99; 8]);
    }
    for n in [0, 1] {
        assert!(matches!(
            prufer_encode(n, &[], &mut work, &mut out),
            Err(Error::InvalidInput { name: "n", .. })
        ));
    }
    assert!(matches!(
        prufer_encode(3, &[0, 1, 1], &mut work, &mut out),
        Err(Error::Length { name: "edges", .. })
    ));
    for code in [&[3][..], &[usize::MAX]] {
        assert!(matches!(
            prufer_decode(code, &mut work, &mut out),
            Err(Error::InvalidInput { name: "code", .. })
        ));
        assert_eq!(out, [99; 8]);
    }
    assert_eq!(out, [99; 8]);
}

#[test]
fn short_buffers_name_the_argument_and_preserve_output() {
    let mut work = [0; 5];
    let mut out = [99; 8];
    for len in 0..3 {
        assert!(matches!(
            prufer_decode(&[0], &mut work[..len], &mut out),
            Err(Error::Length { name: "work", .. })
        ));
        assert!(matches!(
            prufer_encode(3, &[0, 1, 0, 2], &mut work[..len], &mut out),
            Err(Error::Length { name: "work", .. })
        ));
    }
    for len in 0..4 {
        assert!(matches!(
            prufer_decode(&[0], &mut work, &mut out[..len]),
            Err(Error::Length { name: "out", .. })
        ));
    }
    assert!(matches!(
        prufer_encode(3, &[0, 1, 0, 2], &mut work, &mut []),
        Err(Error::Length { name: "out", .. })
    ));
    assert_eq!(out, [99; 8]);
    assert!(prufer_encode(usize::MAX, &[], &mut work, &mut out).is_err());
}
