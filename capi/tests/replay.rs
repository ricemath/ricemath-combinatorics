//! Replays the fixtures through the C exports, checks errors, coverage and threads.
use core::ptr::{null, null_mut};
use ricemath_combinatorics_capi::*;

const NONE: *mut Detail = null_mut();

#[cfg(test)]
fn rows(function: &str) -> Vec<(String, String)> {
    let text = include_str!("../../tests/fixtures/values.tsv");
    let found: Vec<(String, String)> = text
        .lines()
        .skip(2)
        .filter_map(|line| {
            let c: Vec<&str> = line.split('\t').collect();
            (c[0] == function).then(|| (c[1].to_string(), c[3].to_string()))
        })
        .collect();
    assert!(!found.is_empty(), "no fixture rows for {function}");
    found
}

#[cfg(test)]
fn list(text: &str) -> Vec<usize> {
    text.split(',')
        .filter(|t| !t.is_empty())
        .map(|t| t.parse().unwrap())
        .collect()
}

#[cfg(test)]
fn join(items: &[usize]) -> String {
    let parts: Vec<String> = items.iter().map(ToString::to_string).collect();
    parts.join(",")
}

#[cfg(test)]
fn big(v: &U128) -> String {
    ((u128::from(v.hi) << 64) | u128::from(v.lo)).to_string()
}

#[cfg(test)]
fn unbig(text: &str) -> U128 {
    let v: u128 = text.parse().unwrap();
    U128 {
        lo: u64::try_from(v & u128::from(u64::MAX)).unwrap(),
        hi: u64::try_from(v >> 64).unwrap(),
    }
}

#[test]
fn scalar_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("permutation_rank") {
        let p = list(&args);
        let mut out = U128 { lo: 0, hi: 0 };
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st =
            unsafe { rm_combinatorics_permutation_rank(p.as_ptr(), p.len(), &raw mut out, NONE) };
        assert_eq!((st, big(&out)), (RM_OK, value), "permutation_rank {args}");
        let mut back = vec![0_usize; p.len()];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_permutation_unrank(out, back.as_mut_ptr(), back.len(), NONE)
        };
        assert_eq!((st, back), (RM_OK, p));
    }
}

#[test]
fn order_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("order") {
        let p = list(&args);
        let mut out = U128 { lo: 0, hi: 0 };
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe { rm_combinatorics_order(p.as_ptr(), p.len(), &raw mut out, NONE) };
        assert_eq!((st, big(&out)), (RM_OK, value), "order {args}");
    }
}

#[test]
fn inversions_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("inversions") {
        let p = list(&args);
        let mut out = 0_u64;
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe { rm_combinatorics_inversions(p.as_ptr(), p.len(), &raw mut out, NONE) };
        assert_eq!((st, out.to_string()), (RM_OK, value), "inversions {args}");
    }
}

#[test]
fn gray_encode_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("gray_encode") {
        let x: u64 = args.parse().unwrap();
        let (mut code, mut back) = (0_u64, 0_u64);
        assert_eq!(
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            unsafe { rm_combinatorics_gray_encode(x, &raw mut code, NONE) },
            RM_OK
        );
        assert_eq!(
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            unsafe { rm_combinatorics_gray_decode(code, &raw mut back, NONE) },
            RM_OK
        );
        assert_eq!((code.to_string(), back), (value, x));
    }
}

#[test]
fn set_partition_rank_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("set_partition_rank") {
        let g = list(&args);
        let mut out = U128 { lo: 0, hi: 0 };
        let st =
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            unsafe { rm_combinatorics_set_partition_rank(g.as_ptr(), g.len(), &raw mut out, NONE) };
        assert_eq!((st, big(&out)), (RM_OK, value), "set_partition_rank {args}");
        let mut back = vec![0_usize; g.len()];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_set_partition_unrank(out, back.as_mut_ptr(), back.len(), NONE)
        };
        assert_eq!((st, back), (RM_OK, g));
    }
}

#[test]
fn combination_rank_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("combination_rank") {
        let (n, items) = args.split_once(';').unwrap();
        let (n, items) = (n.parse().unwrap(), list(items));
        let mut out = U128 { lo: 0, hi: 0 };
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_combination_rank(n, items.as_ptr(), items.len(), &raw mut out, NONE)
        };
        assert_eq!((st, big(&out)), (RM_OK, value), "combination_rank {args}");
        let mut back = vec![0_usize; items.len()];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_combination_unrank(n, out, back.as_mut_ptr(), back.len(), NONE)
        };
        assert_eq!((st, back), (RM_OK, items));
    }
}

#[test]
fn count_fixtures_have_the_same_bits_through_c() {
    for (name, bracelet) in [("necklace_count", false), ("bracelet_count", true)] {
        for (args, value) in rows(name) {
            let (n, k) = args.split_once(';').unwrap();
            let (n, k): (usize, usize) = (n.parse().unwrap(), k.parse().unwrap());
            let mut out = U128 { lo: 0, hi: 0 };
            let count = if bracelet {
                rm_combinatorics_bracelet_count
            } else {
                rm_combinatorics_necklace_count
            };
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            let st = unsafe { count(n, k, &raw mut out, NONE) };
            assert_eq!((st, big(&out)), (RM_OK, value), "{name} {args}");
        }
    }
}

#[test]
fn least_rotation_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("least_rotation") {
        let items: Vec<u64> = list(&args).iter().map(|&x| x as u64).collect();
        let mut out = 0_usize;
        let st =
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            unsafe { rm_combinatorics_least_rotation(items.as_ptr(), items.len(), &raw mut out, NONE) };
        assert_eq!(
            (st, out.to_string()),
            (RM_OK, value),
            "least_rotation {args}"
        );
    }
}

#[test]
fn list_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("inverse") {
        let p = list(&args);
        let mut out = vec![0_usize; p.len()];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_inverse(p.as_ptr(), p.len(), out.as_mut_ptr(), out.len(), NONE)
        };
        assert_eq!((st, join(&out)), (RM_OK, value), "inverse {args}");
    }
}

#[test]
fn compose_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("compose") {
        let (p, q) = args.split_once(';').unwrap();
        let (p, q) = (list(p), list(q));
        let mut out = vec![0_usize; p.len()];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_compose(
                p.as_ptr(),
                p.len(),
                q.as_ptr(),
                q.len(),
                out.as_mut_ptr(),
                out.len(),
                NONE,
            )
        };
        assert_eq!((st, join(&out)), (RM_OK, value), "compose {args}");
    }
}

#[test]
fn cycle_type_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("cycle_type") {
        let p = list(&args);
        let mut out = vec![0_usize; p.len()];
        let mut count = 0;
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_cycle_type(
                p.as_ptr(),
                p.len(),
                out.as_mut_ptr(),
                out.len(),
                &raw mut count,
                NONE,
            )
        };
        assert_eq!(
            (st, join(&out[..count])),
            (RM_OK, value),
            "cycle_type {args}"
        );
    }
}

#[test]
fn prufer_encode_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("prufer_encode") {
        let (n, edges) = args.split_once(';').unwrap();
        let (n, edges): (usize, _) = (n.parse().unwrap(), list(edges));
        let mut work = vec![0_usize; n];
        let mut out = vec![0_usize; n - 2];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_prufer_encode(
                n,
                edges.as_ptr(),
                edges.len(),
                work.as_mut_ptr(),
                n,
                out.as_mut_ptr(),
                n - 2,
                NONE,
            )
        };
        assert_eq!((st, join(&out)), (RM_OK, value), "prufer_encode {args}");
        let mut tree = vec![0_usize; 2 * (n - 1)];
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        let st = unsafe {
            rm_combinatorics_prufer_decode(
                out.as_ptr(),
                out.len(),
                work.as_mut_ptr(),
                n,
                tree.as_mut_ptr(),
                tree.len(),
                NONE,
            )
        };
        assert_eq!(st, RM_OK);
        let norm = |e: &[usize]| {
            let mut v: Vec<_> = e
                .chunks(2)
                .map(|c| (c[0].min(c[1]), c[0].max(c[1])))
                .collect();
            v.sort_unstable();
            v
        };
        assert_eq!(norm(&tree), norm(&edges));
    }
}

#[test]
fn enumeration_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("next_permutation") {
        let mut items: Vec<u64> = list(&args).iter().map(|&x| x as u64).collect();
        items.sort_unstable();
        let mut seen = Vec::new();
        loop {
            seen.push(join(
                &items
                    .iter()
                    .map(|&x| usize::try_from(x).unwrap())
                    .collect::<Vec<_>>(),
            ));
            let mut more = 0;
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            let st = unsafe {
                rm_combinatorics_next_permutation(
                    items.as_mut_ptr(),
                    items.len(),
                    &raw mut more,
                    NONE,
                )
            };
            assert_eq!(st, RM_OK);
            if more == 0 {
                break;
            }
        }
        assert_eq!(seen.join("|"), value);
    }
}

#[test]
fn integer_partitions_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("integer_partitions") {
        let n: usize = args.parse().unwrap();
        let (mut parts, mut len) = (vec![0_usize; n + 1], 1);
        parts[0] = n;
        let mut seen = vec![join(&parts[..len])];
        loop {
            let (mut new_len, mut more) = (0, 0);
            // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
            let st = unsafe {
                rm_combinatorics_next_integer_partition(
                    parts.as_mut_ptr(),
                    parts.len(),
                    len,
                    &raw mut new_len,
                    &raw mut more,
                    NONE,
                )
            };
            assert_eq!(st, RM_OK);
            if more == 0 {
                break;
            }
            len = new_len;
            seen.push(join(&parts[..len]));
        }
        assert_eq!(seen.join("|"), value);
    }
}

#[test]
fn necklaces_fixtures_have_the_same_bits_through_c() {
    for (args, value) in rows("necklaces") {
        let (n, k) = args.split_once(';').unwrap();
        let (n, k): (usize, usize) = (n.parse().unwrap(), k.parse().unwrap());
        let mut word = vec![0_usize; n];
        let mut seen = vec![join(&word)];
        loop {
            let mut more = 0;
            let st =
                // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
                unsafe { rm_combinatorics_next_necklace(k, word.as_mut_ptr(), n, &raw mut more, NONE) };
            assert_eq!(st, RM_OK);
            if more == 0 {
                break;
            }
            seen.push(join(&word));
        }
        assert_eq!(seen.join("|"), value);
    }
}

#[test]
fn null_pointers_and_rejected_inputs_give_status_detail_and_no_output() {
    let text = |a: &[u8]| {
        String::from_utf8_lossy(&a[..a.iter().position(|&b| b == 0).unwrap()]).to_string()
    };
    let fresh = || Detail {
        kind: -1,
        name: [0; 32],
        reason: [0; 96],
    };
    let p = [0_usize, 0, 1];
    let mut out = unbig("77");
    let mut d = fresh();
    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
    let st = unsafe { rm_combinatorics_permutation_rank(p.as_ptr(), 3, &raw mut out, &raw mut d) };
    assert_eq!(
        (st, d.kind, big(&out), text(&d.name)),
        (
            RM_INVALID_INPUT,
            RM_INVALID_INPUT,
            "77".into(),
            "permutation".into()
        )
    );
    assert_ne!(text(&d.reason), "");
    let mut d = fresh();
    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
    let st = unsafe { rm_combinatorics_permutation_rank(null(), 3, &raw mut out, &raw mut d) };
    assert_eq!(
        (st, d.kind, big(&out), text(&d.name)),
        (RM_NULL_POINTER, RM_NULL_POINTER, "77".into(), "p".into())
    );
    let mut d = fresh();
    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
    let st = unsafe { rm_combinatorics_permutation_rank(p.as_ptr(), 3, null_mut(), &raw mut d) };
    assert_eq!((st, text(&d.name)), (RM_NULL_POINTER, "out".into()));
    let (src, mut short) = ([1_usize, 0, 2], [9_usize, 9]);
    let mut d = fresh();
    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
    let st =
        unsafe { rm_combinatorics_inverse(src.as_ptr(), 3, short.as_mut_ptr(), 2, &raw mut d) };
    assert_eq!(
        (st, short, text(&d.name), text(&d.reason)),
        (
            RM_LENGTH,
            [9, 9],
            "out".into(),
            "length 2, expected 3".into()
        )
    );
    let mut d = fresh();
    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
    let st = unsafe { rm_combinatorics_necklace_count(200, 200, &raw mut out, &raw mut d) };
    assert_eq!((st, big(&out)), (RM_OVERFLOW, "77".into()));
    assert_eq!(d.kind, RM_OVERFLOW);
    let mut items = [2_usize, 1];
    let mut more = 5;
    let st =
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        unsafe { rm_combinatorics_next_combination(4, items.as_mut_ptr(), 2, &raw mut more, NONE) };
    assert_eq!((st, items, more), (RM_INVALID_INPUT, [2, 1], 5));
    let mut growth = [0_usize, 2];
    let st =
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        unsafe { rm_combinatorics_next_set_partition(growth.as_mut_ptr(), 2, &raw mut more, NONE) };
    assert_eq!((st, growth, more), (RM_INVALID_INPUT, [0, 2], 5));
    let mut v = 3_u64;
    assert_eq!(
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        unsafe { rm_combinatorics_gray_encode(1, null_mut(), NONE) },
        RM_NULL_POINTER
    );
    assert_eq!(
        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
        unsafe { rm_combinatorics_gray_decode(1, &raw mut v, NONE) },
        RM_OK
    );
}

#[test]
fn every_public_function_of_the_crate_has_a_c_export() {
    let export = include_str!("../src/lib.rs");
    let modules = [
        ("arithmetic", include_str!("../../src/arithmetic.rs")),
        ("combination", include_str!("../../src/combination.rs")),
        ("gray", include_str!("../../src/gray.rs")),
        ("necklace", include_str!("../../src/necklace.rs")),
        ("partition", include_str!("../../src/partition.rs")),
        ("permutation", include_str!("../../src/permutation.rs")),
        ("tree", include_str!("../../src/tree.rs")),
    ];
    let mut found = 0;
    for (module, source) in modules {
        for line in source.lines() {
            let Some(rest) = line
                .strip_prefix("pub fn ")
                .or_else(|| line.strip_prefix("pub const fn "))
            else {
                continue;
            };
            let name: String = rest
                .chars()
                .take_while(|c| c.is_alphanumeric() || *c == '_')
                .collect();
            let name = if module == "permutation" && name != "next_permutation" {
                format!("permutation_{name}")
            } else {
                name
            };
            assert!(
                export.contains(&format!("fn rm_combinatorics_{name}(")),
                "no export for {name}"
            );
            found += 1;
        }
    }
    assert_eq!(found, 24);
}

#[test]
fn four_threads_use_the_exports_at_once() {
    let handles: Vec<_> = (0..4_usize)
        .map(|t| {
            std::thread::spawn(move || {
                for round in 0..2000_u64 {
                    let n = 3 + (t + usize::try_from(round % 5).unwrap());
                    let mut p = vec![0_usize; n];
                    let fact: u64 = (1..=n as u64).product();
                    let rank = unbig(&((round * 7 + 1) % fact).to_string());
                    assert_eq!(
                        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
                        unsafe {
                            rm_combinatorics_permutation_unrank(rank, p.as_mut_ptr(), n, NONE)
                        },
                        RM_OK
                    );
                    let mut back = U128 { lo: 0, hi: 0 };
                    assert_eq!(
                        // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
                        unsafe {
                            rm_combinatorics_permutation_rank(p.as_ptr(), n, &raw mut back, NONE)
                        },
                        RM_OK
                    );
                    assert_eq!(back, rank);
                    let mut d = Detail {
                        kind: 0,
                        name: [0; 32],
                        reason: [0; 96],
                    };
                    let bad = [1_usize, 1];
                    // SAFETY: each non-null pointer refers to a live, disjoint buffer of the stated size.
                    let st = unsafe {
                        rm_combinatorics_permutation_rank(
                            bad.as_ptr(),
                            2,
                            &raw mut back,
                            &raw mut d,
                        )
                    };
                    assert_eq!((st, d.kind), (RM_INVALID_INPUT, RM_INVALID_INPUT));
                }
            })
        })
        .collect();
    for h in handles {
        h.join().unwrap();
    }
}
