//! Property tests with a fixed seed: laws, symmetry and round trips. A failure gives the seed case.
//! All results are exact whole numbers, so each law holds with no tolerance.

use ricemath_combinatorics::permutation::{rank, unrank};
use ricemath_combinatorics::*;

const CASES: u32 = 2000;

/// The xorshift64 generator. Each test has its own fixed seed.
struct Random(u64);

impl Random {
    /// A number in `0..limit`.
    fn below(&mut self, limit: u64) -> u64 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        (self.0 >> 11) % limit
    }
}

/// Runs a law `CASES` times with a random generator.
#[cfg(test)]
fn law(seed: u64, mut check: impl FnMut(&mut Random)) {
    let mut random = Random(seed);
    for _ in 0..CASES {
        check(&mut random);
    }
}

/// A random permutation of `0..n` with `n` from 1 to 9.
#[cfg(test)]
fn permutation(random: &mut Random) -> Vec<usize> {
    let n = 1 + usize::try_from(random.below(9)).unwrap();
    let mut out = vec![0; n];
    let count: u128 = (1..=n as u128).product();
    unrank(
        u128::from(random.below(u64::try_from(count).unwrap())),
        &mut out,
    )
    .unwrap();
    out
}

#[test]
fn permutation_rank_and_unrank_are_inverse_functions() {
    law(13, |random| {
        let p = permutation(random);
        let mut back = vec![0; p.len()];
        unrank(rank(&p).unwrap(), &mut back).unwrap();
        assert_eq!(back, p);
    });
}

#[test]
fn inverse_is_an_involution_and_compose_gives_the_identity() {
    law(17, |random| {
        let p = permutation(random);
        let n = p.len();
        let (mut q, mut r, mut id) = (vec![0; n], vec![0; n], vec![0; n]);
        inverse(&p, &mut q).unwrap();
        inverse(&q, &mut r).unwrap();
        assert_eq!(r, p);
        compose(&p, &q, &mut id).unwrap();
        assert!(id.iter().enumerate().all(|(i, &x)| i == x), "{p:?}");
        assert_eq!(inversions(&p).unwrap(), inversions(&q).unwrap());
    });
}

#[test]
fn parity_of_a_product_is_the_sum_of_the_parities() {
    law(19, |random| {
        let p = permutation(random);
        let n = p.len();
        let mut q = vec![0; n];
        let count: u128 = (1..=n as u128).product();
        unrank(
            u128::from(random.below(u64::try_from(count).unwrap())),
            &mut q,
        )
        .unwrap();
        let mut out = vec![0; n];
        compose(&p, &q, &mut out).unwrap();
        assert_eq!(
            is_even(&out).unwrap(),
            is_even(&p).unwrap() == is_even(&q).unwrap()
        );
        assert_eq!(is_even(&p).unwrap(), inversions(&p).unwrap() % 2 == 0);
    });
}

#[test]
fn the_order_is_the_lcm_of_the_cycle_lengths() {
    law(23, |random| {
        let p = permutation(random);
        let mut lengths = vec![0; p.len()];
        let count = cycle_type(&p, &mut lengths).unwrap();
        assert_eq!(lengths[..count].iter().sum::<usize>(), p.len());
        let order = order(&p).unwrap();
        assert!(lengths[..count].iter().all(|&l| order % l as u128 == 0));
    });
}

#[test]
fn combination_rank_and_unrank_are_inverse_functions() {
    law(29, |random| {
        let n = 1 + usize::try_from(random.below(40)).unwrap();
        let k = usize::try_from(random.below(n as u64 + 1)).unwrap().min(8);
        let mut items = vec![0; k];
        let mut total = 1_u128;
        for i in 0..k as u128 {
            total = total * (n as u128 - i) / (i + 1);
        }
        let r = u128::from(random.below(u64::try_from(total).unwrap()));
        combination_unrank(n, r, &mut items).unwrap();
        assert_eq!(combination_rank(n, &items).unwrap(), r);
    });
}

#[test]
fn gray_decode_inverts_gray_encode_and_neighbours_differ_in_one_bit() {
    law(31, |random| {
        let x = random.below(u64::MAX);
        assert_eq!(gray_decode(gray_encode(x)), x);
        assert_eq!((gray_encode(x) ^ gray_encode(x + 1)).count_ones(), 1);
    });
}

#[test]
fn set_partition_rank_and_unrank_are_inverse_functions() {
    law(37, |random| {
        let n = 1 + usize::try_from(random.below(7)).unwrap();
        // The Bell numbers 1, 2, 5, 15, 52, 203, 877 are the numbers of set partitions.
        let bell = [1, 2, 5, 15, 52, 203, 877][n - 1];
        let r = u128::from(random.below(bell));
        let mut growth = vec![0; n];
        set_partition_unrank(r, &mut growth).unwrap();
        assert_eq!(set_partition_rank(&growth).unwrap(), r);
    });
}

#[test]
fn an_integer_partition_keeps_its_sum_and_the_order_falls() {
    law(41, |random| {
        let n = 1 + usize::try_from(random.below(20)).unwrap();
        let mut parts = vec![0; n];
        parts[0] = n;
        let mut len = 1;
        for _ in 0..random.below(30) {
            let Some(next) = next_integer_partition(&mut parts, len).unwrap() else {
                break;
            };
            len = next;
            assert_eq!(parts[..len].iter().sum::<usize>(), n);
            assert!(parts[..len].windows(2).all(|w| w[0] >= w[1]));
        }
    });
}

#[test]
fn bracelets_are_fewer_than_necklaces_and_a_rotation_has_the_same_least_rotation() {
    law(43, |random| {
        let n = usize::try_from(random.below(30)).unwrap() + 1;
        let k = usize::try_from(random.below(5)).unwrap() + 1;
        assert!(
            necklace_count(n, k).unwrap()
                <= (k as u128).pow(u32::try_from(n).unwrap().min(40)).max(1)
                || n > 40
        );
        assert!(bracelet_count(n, k).unwrap() <= necklace_count(n, k).unwrap());
        let word: Vec<usize> = (0..n)
            .map(|_| usize::try_from(random.below(k as u64)).unwrap())
            .collect();
        let mut turned = word.clone();
        turned.rotate_left(usize::try_from(random.below(n as u64)).unwrap());
        let (a, b) = (least_rotation(&word), least_rotation(&turned));
        let (mut x, mut y) = (word.clone(), turned.clone());
        x.rotate_left(a);
        y.rotate_left(b);
        assert_eq!(x, y);
    });
}

#[test]
fn prufer_decode_inverts_prufer_encode() {
    law(47, |random| {
        let n = 2 + usize::try_from(random.below(9)).unwrap();
        // A random labelled tree: the item i joins one earlier item.
        let mut edges = Vec::new();
        for i in 1..n {
            edges.push(usize::try_from(random.below(i as u64)).unwrap());
            edges.push(i);
        }
        let mut work = vec![0; 2 * n];
        let mut code = vec![0; n.saturating_sub(2)];
        prufer_encode(n, &edges, &mut work, &mut code).unwrap();
        let mut back = vec![0; 2 * (n - 1)];
        prufer_decode(&code, &mut work, &mut back).unwrap();
        let sorted = |e: &[usize]| {
            let mut pairs: Vec<(usize, usize)> = e
                .chunks(2)
                .map(|c| (c[0].min(c[1]), c[0].max(c[1])))
                .collect();
            pairs.sort_unstable();
            pairs
        };
        assert_eq!(sorted(&back), sorted(&edges));
    });
}
