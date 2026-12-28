//! SVERIF-2: fresh oracle points, edges, properties and error variants of docs/sverif/dod.md.
#[cfg(test)]
mod common;

use ricemath_combinatorics::permutation::{MAX_LEN, next_permutation, rank, unrank};
use ricemath_combinatorics::{
    Error, bracelet_count, combination_rank, combination_unrank, compose, cycle_type, gray_decode,
    gray_encode, inverse, inversions, is_even, least_rotation, necklace_count, next_combination,
    next_integer_partition, next_necklace, next_set_partition, order, prufer_decode, prufer_encode,
    set_partition_rank, set_partition_unrank,
};

/// One fresh point: the arguments and the oracle value.
struct Point {
    /// The arguments.
    args: Vec<&'static str>,
    /// The oracle value.
    value: &'static str,
}

/// The fresh points of one function.
#[cfg(test)]
fn points(function: &str) -> Vec<Point> {
    let text = include_str!("sverif/generated/fresh_points.tsv");
    let found: Vec<Point> = text
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<&str> = line.split('\t').collect();
            (c[0] == function).then(|| Point {
                args: c[1].split(';').collect(),
                value: c[2],
            })
        })
        .collect();
    assert!(!found.is_empty(), "no fresh points for {function}");
    found
}

/// A list of numbers from its text.
#[cfg(test)]
fn nums(text: &str) -> Vec<usize> {
    common::list(text)
}

#[test]
fn header_names_the_generator_and_no_point_is_a_fixture() {
    let text = include_str!("sverif/generated/fresh_points.tsv");
    let head = text.lines().next().unwrap();
    assert!(
        head.starts_with("# generator: tools/sverif/fresh_points.py 20"),
        "{head}"
    );
    assert!(head.contains(" mpmath "), "{head}");
    for line in text.lines().skip(2) {
        let c: Vec<&str> = line.split('\t').collect();
        let fixture_name = c[0];
        // These two functions have `fixture: none`, so no fixture row can repeat.
        if matches!(fixture_name, "next_combination" | "next_set_partition") {
            continue;
        }
        let args: Vec<&str> = c[1].split(';').collect();
        assert!(
            !common::rows(fixture_name).iter().any(|r| r.args == args),
            "fixture row repeated: {line}"
        );
    }
}

#[test]
fn permutation_points() {
    for pt in points("permutation_rank") {
        let p = nums(pt.args[0]);
        let place: u128 = pt.value.parse().unwrap();
        assert_eq!(rank(&p), Ok(place));
        let mut out = vec![0; p.len()];
        unrank(place, &mut out).unwrap();
        assert_eq!(out, p);
    }
    for pt in points("next_permutation") {
        let mut items = nums(pt.args[0]);
        let mut seen = vec![items.clone()];
        while next_permutation(&mut items) {
            seen.push(items.clone());
        }
        let want: Vec<Vec<usize>> = pt.value.split('|').map(nums).collect();
        assert_eq!(seen, want);
    }
}

#[test]
fn arithmetic_points() {
    for pt in points("inverse") {
        let p = nums(pt.args[0]);
        let mut out = vec![0; p.len()];
        inverse(&p, &mut out).unwrap();
        assert_eq!(out, nums(pt.value));
    }
    for pt in points("inversions") {
        let p = nums(pt.args[0]);
        assert_eq!(inversions(&p), Ok(pt.value.parse().unwrap()));
        let even = pt.value.parse::<u64>().unwrap() % 2 == 0;
        assert_eq!(is_even(&p), Ok(even));
    }
    for pt in points("cycle_type") {
        let p = nums(pt.args[0]);
        let want = nums(pt.value);
        let mut out = vec![0; p.len()];
        let count = cycle_type(&p, &mut out).unwrap();
        assert_eq!(&out[..count], want.as_slice());
    }
    for pt in points("order") {
        assert_eq!(order(&nums(pt.args[0])), Ok(pt.value.parse().unwrap()));
    }
    for pt in points("compose") {
        let (p, q) = (nums(pt.args[0]), nums(pt.args[1]));
        let mut out = vec![0; p.len()];
        compose(&p, &q, &mut out).unwrap();
        assert_eq!(out, nums(pt.value));
    }
}

#[test]
fn combination_and_gray_points() {
    for pt in points("combination_rank") {
        let n: usize = pt.args[0].parse().unwrap();
        let items = nums(pt.args[1]);
        let place: u128 = pt.value.parse().unwrap();
        assert_eq!(combination_rank(n, &items), Ok(place));
        let mut out = vec![0; items.len()];
        combination_unrank(n, place, &mut out).unwrap();
        assert_eq!(out, items);
    }
    for pt in points("gray_encode") {
        let v: u64 = pt.args[0].parse().unwrap();
        let want: u64 = pt.value.parse().unwrap();
        assert_eq!(gray_encode(v), want);
        assert_eq!(gray_decode(want), v);
    }
}

#[test]
fn partition_and_necklace_points() {
    for pt in points("set_partition_rank") {
        let g = nums(pt.args[0]);
        let place: u128 = pt.value.parse().unwrap();
        assert_eq!(set_partition_rank(&g), Ok(place));
        let mut out = vec![0; g.len()];
        set_partition_unrank(place, &mut out).unwrap();
        assert_eq!(out, g);
    }
    for pt in points("integer_partitions") {
        let n: usize = pt.args[0].parse().unwrap();
        let mut parts = vec![0; n];
        parts[0] = n;
        let mut len = 1;
        let mut seen = vec![parts[..len].to_vec()];
        while let Some(next) = next_integer_partition(&mut parts, len).unwrap() {
            len = next;
            seen.push(parts[..len].to_vec());
        }
        let want: Vec<Vec<usize>> = pt.value.split('|').map(nums).collect();
        assert_eq!(seen, want);
    }
    for pt in points("necklace_count") {
        let (n, k) = (pt.args[0].parse().unwrap(), pt.args[1].parse().unwrap());
        if pt.value == "OVERFLOW" {
            assert!(
                matches!(necklace_count(n, k), Err(Error::Overflow { .. })),
                "{n} {k}"
            );
        } else {
            assert_eq!(
                necklace_count(n, k),
                Ok(pt.value.parse().unwrap()),
                "{n} {k}"
            );
        }
    }
    for pt in points("bracelet_count") {
        let (n, k) = (pt.args[0].parse().unwrap(), pt.args[1].parse().unwrap());
        if pt.value == "OVERFLOW" {
            assert!(
                matches!(bracelet_count(n, k), Err(Error::Overflow { .. })),
                "{n} {k}"
            );
        } else {
            assert_eq!(
                bracelet_count(n, k),
                Ok(pt.value.parse().unwrap()),
                "{n} {k}"
            );
        }
    }
    for pt in points("least_rotation") {
        assert_eq!(least_rotation(&nums(pt.args[0])), pt.value.parse().unwrap());
    }
}

#[test]
fn prufer_points() {
    for pt in points("prufer_encode") {
        let n: usize = pt.args[0].parse().unwrap();
        let edges = nums(pt.args[1]);
        let mut work = vec![0; n];
        let mut out = vec![0; n - 2];
        prufer_encode(n, &edges, &mut work, &mut out).unwrap();
        assert_eq!(out, nums(pt.value));
        let mut back = vec![0; 2 * (n - 1)];
        prufer_decode(&out, &mut work, &mut back).unwrap();
        let pairs = |e: &[usize]| {
            let mut v: Vec<(usize, usize)> = e
                .chunks(2)
                .map(|c| (c[0].min(c[1]), c[0].max(c[1])))
                .collect();
            v.sort_unstable();
            v
        };
        assert_eq!(pairs(&back), pairs(&edges));
    }
}

#[test]
fn empty_and_edge_inputs() {
    assert_eq!(rank(&[]), Ok(0));
    assert_eq!(inversions(&[]), Ok(0));
    assert_eq!(is_even(&[]), Ok(true));
    assert_eq!(order(&[]), Ok(1));
    assert_eq!(cycle_type(&[], &mut []), Ok(0));
    assert_eq!(inverse(&[], &mut []), Ok(()));
    assert_eq!(compose(&[], &[], &mut []), Ok(()));
    assert_eq!(least_rotation::<u8>(&[]), 0);
    assert_eq!(gray_encode(0), 0);
    assert_eq!(gray_encode(u64::MAX), 0x8000_0000_0000_0000);
    assert_eq!(gray_decode(0), 0);
    assert_eq!(gray_decode(u64::MAX), 0xAAAA_AAAA_AAAA_AAAA);
    assert_eq!(least_rotation(&[1, 2, 1, 2]), 0);
    assert_eq!(least_rotation(&[2, 1, 2, 1]), 1);
    assert_eq!(least_rotation(&["b", "a"]), 1);
    assert_eq!(least_rotation(&[-1_i32, 5]), 0);
}

#[test]
fn length_limits() {
    assert_eq!(MAX_LEN, 34);
    let last: Vec<usize> = (0..34).rev().collect();
    assert!(rank(&last).is_ok());
    assert!(rank(&(0..35).collect::<Vec<_>>()).is_err());
    let mut out = [0; 34];
    assert!(unrank(u128::MAX, &mut out).is_err());
    let mut growth = [0; 25];
    assert!(set_partition_rank(&growth).is_ok());
    assert!(set_partition_rank(&[0; 26]).is_err());
    assert!(set_partition_unrank(0, &mut growth).is_ok());
    assert!(set_partition_unrank(0, &mut [0; 26]).is_err());
    assert!(!next_set_partition(&mut [0; 26]));
}

#[test]
fn error_variants() {
    assert!(matches!(rank(&[0, 0]), Err(Error::InvalidInput { .. })));
    assert!(matches!(rank(&[0, 2]), Err(Error::InvalidInput { .. })));
    assert!(matches!(
        inverse(&[1, 0], &mut [0]),
        Err(Error::Length {
            expected: 2,
            found: 1,
            ..
        })
    ));
    assert!(matches!(
        inverse(&[1, 1], &mut [0, 0]),
        Err(Error::InvalidInput { name: "p", .. })
    ));
    assert!(compose(&[0, 1], &[0], &mut [0, 0]).is_err());
    assert!(matches!(
        cycle_type(&[1, 0], &mut []),
        Err(Error::Length { .. })
    ));
    let mut tail = [9, 9, 9];
    inverse(&[1, 0], &mut tail).unwrap_or_default();
    assert_eq!(tail, [1, 0, 9]);
    assert!(matches!(
        necklace_count(200, 100),
        Err(Error::Overflow { .. })
    ));
}

#[test]
fn count_error_variants() {
    assert!(matches!(
        combination_rank(200, &(100..200).collect::<Vec<_>>()),
        Err(Error::Overflow { .. })
    ));
    assert!(matches!(
        necklace_count(3, 0),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        bracelet_count(3, 0),
        Err(Error::InvalidInput { .. })
    ));
    assert_eq!(necklace_count(0, 3), Ok(1));
    assert_eq!(bracelet_count(0, 3), Ok(1));
    assert_eq!(necklace_count(7, 1), Ok(1));
    assert!(necklace_count(usize::MAX, 2).is_err());
    assert!(necklace_count(3, usize::MAX).is_err());
    assert!(bracelet_count(usize::MAX, 2).is_err());
    assert!(bracelet_count(3, usize::MAX).is_err());
    assert_ne!(format!("{}", Error::Write), "");
}

#[test]
fn order_overflow_and_binomial_limits() {
    // The primes up to 103 give a product above 2^128 (lcm of coprime cycles).
    let primes: Vec<usize> = (2..=103).filter(|m| (2..*m).all(|d| m % d != 0)).collect();
    let mut p = Vec::new();
    let mut at = 0;
    for size in primes {
        for i in 0..size {
            p.push(at + (i + 1) % size);
        }
        at += size;
    }
    assert!(matches!(order(&p), Err(Error::Overflow { .. })));
    // The central binomial C(125, 62) fits and the code gives it.
    let items: Vec<usize> = (0..62).collect();
    assert!(combination_rank(125, &items).is_ok());
}

#[test]
fn combination_rank_near_the_u128_limit() {
    // The first subset has rank zero even when the unreduced product
    // in the binomial recurrence does not fit in u128.
    let items: Vec<usize> = (0..65).collect();
    assert_eq!(combination_rank(130, &items), Ok(0));
}

#[test]
fn combination_rules() {
    assert!(matches!(
        combination_rank(5, &[2, 2]),
        Err(Error::InvalidInput { .. })
    ));
    assert!(matches!(
        combination_rank(5, &[1, 5]),
        Err(Error::InvalidInput { .. })
    ));
    assert!(combination_unrank(5, 10, &mut [0, 0]).is_err());
    assert!(combination_unrank(3, 0, &mut [0; 4]).is_err());
    let mut bad = [3, 1];
    assert!(!next_combination(5, &mut bad));
    assert_eq!(bad, [3, 1]);
    let mut last = [3, 4];
    assert!(!next_combination(5, &mut last));
    assert_eq!(last, [0, 1]);
    assert!(!next_combination(5, &mut []));
    let mut full = [0, 1, 2];
    assert!(!next_combination(3, &mut full));
    let mut count = 1;
    let mut s = [0, 1, 2];
    while next_combination(6, &mut s) {
        count += 1;
    }
    assert_eq!(count, 20);
}

#[test]
fn partition_rules() {
    assert!(set_partition_rank(&[1]).is_err());
    assert!(set_partition_rank(&[0, 2]).is_err());
    assert!(set_partition_unrank(5, &mut [0, 0]).is_err());
    let mut last = [0, 1];
    assert!(!next_set_partition(&mut last));
    assert_eq!(last, [0, 0]);
    let mut bad = [1, 0];
    assert!(!next_set_partition(&mut bad));
    assert_eq!(bad, [1, 0]);
    let mut ones = [1, 1, 1];
    assert_eq!(next_integer_partition(&mut ones, 3), Ok(None));
    let mut parts = [2, 2];
    assert!(matches!(
        next_integer_partition(&mut parts, 2),
        Err(Error::Length { .. })
    ));
    assert_eq!(parts, [2, 2]);
    let mut zero = [3, 0];
    assert!(matches!(
        next_integer_partition(&mut zero, 2),
        Err(Error::InvalidInput { .. })
    ));
    let mut rising = [1, 2];
    assert!(matches!(
        next_integer_partition(&mut rising, 2),
        Err(Error::InvalidInput { .. })
    ));
    assert!(next_integer_partition(&mut [1], 5).is_err());
    // len = 0 is the empty partition: no successor, no error, no buffer change.
    let mut inactive = [0, 2, 1];
    let before = inactive;
    assert_eq!(next_integer_partition(&mut inactive, 0), Ok(None));
    assert_eq!(inactive, before);
    assert_eq!(next_integer_partition(&mut [], 0), Ok(None));
}

#[test]
fn necklace_rules() {
    let mut items = [0, 0, 0];
    assert!(matches!(
        next_necklace(0, &mut items),
        Err(Error::InvalidInput { .. })
    ));
    let mut big = [0, 3];
    assert!(next_necklace(2, &mut big).is_err());
    assert_eq!(big, [0, 3]);
    let mut turned = [1, 0];
    assert!(next_necklace(2, &mut turned).is_err());
    assert_eq!(turned, [1, 0]);
    let mut last = [1, 1, 1];
    assert_eq!(next_necklace(2, &mut last), Ok(false));
    assert_eq!(last, [0, 0, 0]);
    for (n, k) in [(5_usize, 2_usize), (6, 3), (7, 2)] {
        let mut w = vec![0; n];
        let mut count = 1_u128;
        while next_necklace(k, &mut w).unwrap() {
            assert_eq!(least_rotation(&w), 0);
            count += 1;
        }
        assert_eq!(Ok(count), necklace_count(n, k));
    }
    let two: Vec<u128> = (1..=10).map(|n| necklace_count(n, 2).unwrap()).collect();
    assert_eq!(two, [2, 3, 4, 6, 8, 14, 20, 36, 60, 108]);
}

#[test]
fn tree_rules() {
    let (mut w, mut o) = ([0; 4], [0; 2]);
    assert!(prufer_encode(1, &[], &mut w, &mut o).is_err());
    assert!(prufer_encode(4, &[0, 1, 1], &mut w, &mut o).is_err());
    assert!(prufer_encode(4, &[0, 1, 1, 2, 2, 4], &mut w, &mut o).is_err());
    assert!(prufer_encode(4, &[0, 1, 1, 2, 2, 0], &mut w, &mut o).is_err());
    assert!(prufer_encode(4, &[0, 1, 0, 1, 2, 3], &mut w, &mut o).is_err());
    assert!(prufer_encode(4, &[0, 0, 1, 2, 2, 3], &mut w, &mut o).is_err());
    let mut o1 = [7; 1];
    assert!(matches!(
        prufer_encode(4, &[0, 1, 1, 2, 2, 3], &mut w, &mut o1),
        Err(Error::Length { .. })
    ));
    assert_eq!(o1, [7]);
    let mut short = [0; 3];
    assert!(matches!(
        prufer_encode(4, &[0, 1, 1, 2, 2, 3], &mut short, &mut o),
        Err(Error::Length { .. })
    ));
    let mut e = [0; 2];
    assert_eq!(prufer_decode(&[], &mut [0; 2], &mut e), Ok(()));
    assert_eq!(e, [0, 1]);
    assert!(prufer_decode(&[3], &mut [0; 3], &mut [0; 4]).is_err());
    let mut small = [8; 3];
    assert!(matches!(
        prufer_decode(&[1], &mut [0; 3], &mut small),
        Err(Error::Length { .. })
    ));
    assert_eq!(small, [8; 3]);
}

#[test]
fn properties() {
    let mut p = vec![0, 1, 2, 3, 4];
    let mut last = rank(&p).unwrap();
    assert_eq!(last, 0);
    while next_permutation(&mut p) {
        let r = rank(&p).unwrap();
        assert!(r > last);
        last = r;
    }
    assert_eq!(last, 119);
    for v in 0..(1_u64 << 16) {
        assert_eq!(gray_decode(gray_encode(v)), v);
        assert_eq!((gray_encode(v) ^ gray_encode(v + 1)).count_ones(), 1);
    }
    let mut count = 0;
    let mut g = [0; 6];
    loop {
        count += 1;
        if !next_set_partition(&mut g) {
            break;
        }
    }
    assert_eq!(count, 203);
    let mut q = [0; 4];
    for r in 0..24 {
        unrank(r, &mut q).unwrap();
        let mut inv = [0; 4];
        inverse(&q, &mut inv).unwrap();
        let mut id = [0; 4];
        compose(&q, &inv, &mut id).unwrap();
        assert_eq!(id, [0, 1, 2, 3]);
        assert_eq!(inversions(&q), inversions(&inv));
    }
}

/// All permutations of `n` by `unrank`.
fn all_perms(n: usize) -> Vec<Vec<usize>> {
    let total: u128 = (1..=n as u128).product();
    (0..total)
        .map(|r| {
            let mut p = vec![0; n];
            unrank(r, &mut p).unwrap();
            p
        })
        .collect()
}

/// `base` to the power `exp`, without a cast.
fn pw(base: usize, exp: usize) -> usize {
    (0..exp).fold(1, |a, _| a * base)
}

/// D4.4 to D4.7: parity of compose, cycle type, order, combination rank closure.
#[test]
fn d4_4_to_d4_7_permutation_and_combination_properties() {
    for n in 1..=5 {
        let perms = all_perms(n);
        let fact = perms.len() as u128;
        for p in &perms {
            let mut cyc = vec![0; n];
            let c = cycle_type(p, &mut cyc).unwrap();
            let lens = &cyc[..c];
            assert_eq!(lens.iter().sum::<usize>(), n);
            assert!(lens.windows(2).all(|w| w[0] >= w[1]));
            assert_eq!((n - c) % 2 == 0, is_even(p).unwrap());
            assert_eq!(is_even(p).unwrap(), inversions(p).unwrap() % 2 == 0);
            let o = order(p).unwrap();
            assert_eq!(fact % o, 0);
            let mut inv = vec![0; n];
            inverse(p, &mut inv).unwrap();
            assert_eq!(o, order(&inv).unwrap());
            let mut pow = (0..n).collect::<Vec<_>>();
            for _ in 0..o {
                let mut t = vec![0; n];
                compose(&pow, p, &mut t).unwrap();
                pow = t;
            }
            assert_eq!(pow, (0..n).collect::<Vec<_>>());
            for q in &perms {
                let mut pq = vec![0; n];
                compose(p, q, &mut pq).unwrap();
                assert_eq!(
                    is_even(&pq).unwrap(),
                    is_even(p).unwrap() == is_even(q).unwrap()
                );
            }
        }
    }
    for n in 0..=12_usize {
        for k in 0..=n {
            let total = (0..k).fold(1_u128, |a, i| a * (n - i) as u128 / (i + 1) as u128);
            let mut seen = std::collections::HashSet::new();
            let mut items = vec![0; k];
            for r in 0..total {
                combination_unrank(n, r, &mut items).unwrap();
                assert_eq!(combination_rank(n, &items).unwrap(), r);
                assert!(seen.insert(items.clone()));
            }
            assert_eq!(seen.len() as u128, total);
        }
    }
}

/// D4.14 to D4.16: necklace counts rise with k, least rotation is stable, Pruefer round trip.
#[test]
fn d4_14_to_d4_18_necklace_and_prufer_properties() {
    for n in 1..=12 {
        for k in 1..=8 {
            assert!(necklace_count(n, k).unwrap() <= necklace_count(n, k + 1).unwrap());
            assert!(bracelet_count(n, k).unwrap() <= bracelet_count(n, k + 1).unwrap());
        }
    }
    for n in 1..=6_usize {
        for code in 0..pw(3, n) {
            let w: Vec<usize> = (0..n).map(|i| code / pw(3, i) % 3).collect();
            let s = least_rotation(&w);
            let least: Vec<usize> = (0..n).map(|i| w[(s + i) % n]).collect();
            for r in 0..n {
                let rot: Vec<usize> = (0..n).map(|i| w[(r + i) % n]).collect();
                let s2 = least_rotation(&rot);
                let l2: Vec<usize> = (0..n).map(|i| rot[(s2 + i) % n]).collect();
                assert_eq!(l2, least);
            }
        }
    }
    for n in 3..=7_usize {
        let len = n - 2;
        let mut accepted = 0_usize;
        for c in 0..pw(n, len) {
            let code: Vec<usize> = (0..len).map(|i| c / pw(n, i) % n).collect();
            let mut work = vec![0; n + 2];
            let mut edges = vec![0; 2 * (n - 1)];
            prufer_decode(&code, &mut work, &mut edges).unwrap();
            accepted += 1;
            let mut back = vec![0; len];
            prufer_encode(n, &edges, &mut work, &mut back).unwrap();
            assert_eq!(back, code);
            let mut deg = vec![0_usize; n];
            for &v in &edges {
                deg[v] += 1;
            }
            for (v, d) in deg.iter().enumerate() {
                assert_eq!(code.iter().filter(|&&x| x == v).count(), d - 1);
            }
        }
        assert_eq!(accepted, pw(n, len));
    }
}

/// D4.19: report whether an error leaves the output buffer unchanged.
#[test]
fn d4_19_error_leaves_output_unchanged() {
    let mut out = [9_usize; 3];
    assert!(inverse(&[0, 0, 1], &mut out).is_err());
    assert_eq!(out, [9; 3]);
    let mut out = [9_usize; 3];
    assert!(compose(&[0, 1, 2], &[0, 0, 1], &mut out).is_err());
    assert_eq!(out, [9; 3]);
    let mut out = [9_usize; 2];
    assert!(combination_unrank(3, 99, &mut out).is_err());
    assert_eq!(out, [9; 2]);
    let mut out = [9_usize; 3];
    assert!(unrank(99, &mut out).is_err());
    assert_eq!(out, [9; 3]);
}

/// D3.27: a table of edge calls; no call panics (run in the debug and the release profile).
#[test]
fn d3_27_edge_calls_do_not_panic() {
    let big = usize::MAX;
    let mut e: [usize; 0] = [];
    let mut b = [0_usize; 4];
    let bad = [3_usize, 3, 3];
    let _ = inverse(&[], &mut e);
    let _ = inverse(&bad, &mut b);
    let _ = compose(&[], &[], &mut e);
    let _ = compose(&bad, &[0], &mut b);
    let _ = inversions(&[big, 0]);
    let _ = is_even(&[]);
    let _ = cycle_type(&bad, &mut b);
    let _ = order(&[]);
    let _ = combination_rank(big, &[0, big]);
    let _ = combination_unrank(big, u128::MAX, &mut b);
    let _ = combination_unrank(0, 0, &mut e);
    let _ = next_combination(big, &mut [big - 1, big]);
    let _ = gray_decode(u64::MAX);
    let _ = gray_encode(u64::MAX);
    let _ = least_rotation::<usize>(&[]);
    let _ = next_necklace(0, &mut b);
    let _ = next_necklace(big, &mut b);
    let _ = necklace_count(big, big);
    let _ = bracelet_count(0, 0);
    let _ = bracelet_count(big, 2);
    let _ = set_partition_rank(&[big]);
    let _ = set_partition_unrank(u128::MAX, &mut b);
    let _ = next_set_partition(&mut [big, big]);
    let _ = next_integer_partition(&mut b, big);
    let _ = rank(&[big]);
    let _ = unrank(u128::MAX, &mut b);
    let mut long = [0_usize; 40];
    let _ = unrank(u128::MAX, &mut long);
    let _ = next_permutation(&mut [0_usize; 0]);
    let _ = prufer_encode(big, &[0, 1], &mut b, &mut [0_usize; 2]);
    let _ = prufer_decode(&[big], &mut b, &mut [0_usize; 3]);
}

/// D7.7: the order of `next_combination` and `next_set_partition` equals the oracle order.
#[test]
fn d7_7_next_orders_equal_oracle_orders() {
    for pt in points("next_combination") {
        let n: usize = pt.args[0].parse().unwrap();
        let mut items = nums(pt.args[1]);
        let mut seen = vec![items.clone()];
        while next_combination(n, &mut items) {
            seen.push(items.clone());
        }
        let want: Vec<Vec<usize>> = pt.value.split('|').map(nums).collect();
        assert_eq!(seen, want);
    }
    for pt in points("next_set_partition") {
        let mut g = nums(pt.args[0]);
        let mut seen = vec![g.clone()];
        while next_set_partition(&mut g) {
            seen.push(g.clone());
        }
        let want: Vec<Vec<usize>> = pt.value.split('|').map(nums).collect();
        assert_eq!(seen, want);
    }
}

/// D7.6: kills the missed mutants of the `rank` duplicate check and the `prufer_encode` output limit.
#[test]
fn d7_6_missed_mutants_that_change_a_result() {
    // permutation.rs: a repeated value above zero must be rejected (kills `>>` -> `<<`).
    assert!(rank(&[1, 1]).is_err());
    assert!(rank(&[2, 1, 1]).is_err());
    // tree.rs: `out` needs n - 2 slots, not n / 2 (kills `-` -> `/`).
    let (mut w, mut o) = ([0; 6], [0; 3]);
    let path = [0, 1, 1, 2, 2, 3, 3, 4, 4, 5];
    assert!(matches!(
        prufer_encode(6, &path, &mut w, &mut o),
        Err(Error::Length { .. })
    ));
}
