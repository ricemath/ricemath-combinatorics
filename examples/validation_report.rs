//! Replays every row of `tests/fixtures/values.tsv` against the crate and writes a JSON list with
//! one record for each fixture function: its name, its type, its row count, its error count and
//! its worst error. The functions give exact integers or exact lists, so each record has the type
//! `exact` and the worst error 0. One difference ends the program with an error.
//!
//! Run: `cargo run --example validation_report -- target/validation-report.json`. With no
//! argument the list goes to standard output.

use std::io::Write;

use ricemath_combinatorics::arithmetic::{
    compose, cycle_type, inverse, inversions, is_even, order,
};
use ricemath_combinatorics::combination::{combination_rank, combination_unrank, next_combination};
use ricemath_combinatorics::gray::{gray_decode, gray_encode};
use ricemath_combinatorics::permutation::{next_permutation, rank, unrank};
use ricemath_combinatorics::{
    bracelet_count, least_rotation, necklace_count, next_integer_partition, next_necklace,
    next_set_partition, prufer_decode, prufer_encode, set_partition_rank, set_partition_unrank,
};

#[path = "validation_report/fixtures.rs"]
mod common;

type Check = fn(&common::Row) -> Result<(), String>;

macro_rules! same {
    ($got:expr, $want:expr, $what:expr $(,)?) => {{
        let (got, want) = ($got, $want);
        if got == want {
            Ok(())
        } else {
            Err(format!("{}: got {got:?}, expected {want:?}", $what))
        }
    }};
}

fn arg(row: &common::Row, index: usize) -> Result<&str, String> {
    row.args
        .get(index)
        .copied()
        .ok_or_else(|| "missing argument".to_owned())
}

fn num<T: core::str::FromStr>(text: &str) -> Result<T, String> {
    text.parse().map_err(|_| format!("not a number: {text}"))
}

fn fail<T: core::fmt::Debug>(error: T) -> String {
    format!("{error:?}")
}

fn edge_set(edges: &[usize]) -> Vec<(usize, usize)> {
    let mut result: Vec<(usize, usize)> = edges
        .chunks_exact(2)
        .filter_map(|e| e.first().zip(e.get(1)).map(|(&a, &b)| (a.min(b), a.max(b))))
        .collect();
    result.sort_unstable();
    result
}

fn permutation_rank(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let place: u128 = num(row.value)?;
    same!(rank(&p), Ok(place), "rank")?;
    let mut out = vec![0; p.len()];
    unrank(place, &mut out).map_err(fail)?;
    same!(out, p, "unrank")
}

fn next_perm(row: &common::Row) -> Result<(), String> {
    let mut items: Vec<u32> = common::list(arg(row, 0)?)?;
    let all: Vec<Vec<u32>> = row
        .value
        .split('|')
        .map(common::list)
        .collect::<Result<_, _>>()?;
    for (i, expected) in all.iter().enumerate() {
        same!(&items, expected, "arrangement")?;
        same!(next_permutation(&mut items), i + 1 < all.len(), "more")?;
    }
    same!(Some(&items), all.first(), "wrap")
}

fn inverse_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let mut out = vec![0; p.len()];
    inverse(&p, &mut out).map_err(fail)?;
    same!(out, common::list::<usize>(row.value)?, "inverse")
}

fn compose_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let q: Vec<usize> = common::list(arg(row, 1)?)?;
    let mut out = vec![0; p.len()];
    compose(&p, &q, &mut out).map_err(fail)?;
    same!(out, common::list::<usize>(row.value)?, "compose")
}

fn cycle_type_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let mut out = vec![0; p.len()];
    let count = cycle_type(&p, &mut out).map_err(fail)?;
    out.truncate(count);
    same!(out, common::list::<usize>(row.value)?, "cycle_type")
}

fn inversions_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let expected: u64 = num(row.value)?;
    same!(inversions(&p), Ok(expected), "inversions")?;
    same!(is_even(&p), Ok(expected % 2 == 0), "is_even")
}

fn order_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    same!(order(&p), Ok(num::<u128>(row.value)?), "order")
}

fn combination_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let items: Vec<usize> = common::list(arg(row, 1)?)?;
    let place: u128 = num(row.value)?;
    same!(combination_rank(n, &items), Ok(place), "combination_rank")?;
    let mut out = vec![0; items.len()];
    combination_unrank(n, place, &mut out).map_err(fail)?;
    same!(out, items, "combination_unrank")
}

fn gray_row(row: &common::Row) -> Result<(), String> {
    let v: u64 = num(arg(row, 0)?)?;
    let g: u64 = num(row.value)?;
    same!(gray_encode(v), g, "gray_encode")?;
    same!(gray_decode(g), v, "gray_decode")
}

fn least_rotation_row(row: &common::Row) -> Result<(), String> {
    let items: Vec<usize> = common::list(arg(row, 0)?)?;
    same!(
        least_rotation(&items),
        num::<usize>(row.value)?,
        "least_rotation",
    )
}

fn necklace_count_row(row: &common::Row) -> Result<(), String> {
    let (n, k) = (num(arg(row, 0)?)?, num(arg(row, 1)?)?);
    same!(
        necklace_count(n, k),
        Ok(num::<u128>(row.value)?),
        "necklace_count",
    )
}

fn bracelet_count_row(row: &common::Row) -> Result<(), String> {
    let (n, k) = (num(arg(row, 0)?)?, num(arg(row, 1)?)?);
    same!(
        bracelet_count(n, k),
        Ok(num::<u128>(row.value)?),
        "bracelet_count",
    )
}

fn necklaces_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let k: usize = num(arg(row, 1)?)?;
    let expected: Vec<Vec<usize>> = row
        .value
        .split('|')
        .map(common::list)
        .collect::<Result<_, _>>()?;
    let mut items = vec![0; n];
    let mut found = vec![items.clone()];
    while next_necklace(k, &mut items).map_err(fail)? {
        found.push(items.clone());
    }
    same!(found, expected, "necklaces")
}

fn set_partition_row(row: &common::Row) -> Result<(), String> {
    let growth: Vec<usize> = common::list(arg(row, 0)?)?;
    let place: u128 = num(row.value)?;
    same!(set_partition_rank(&growth), Ok(place), "set_partition_rank")?;
    let mut out = vec![usize::MAX; growth.len()];
    set_partition_unrank(place, &mut out).map_err(fail)?;
    let mut next = growth.clone();
    let more = next_set_partition(&mut next);
    same!(
        more,
        set_partition_rank(&next) == Ok(place + 1),
        "next_set_partition",
    )?;
    same!(out, growth, "set_partition_unrank")
}

fn integer_partitions_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let expected: Vec<Vec<usize>> = row
        .value
        .split('|')
        .map(common::list)
        .collect::<Result<_, _>>()?;
    let mut parts = vec![0; n];
    if let Some(first) = parts.first_mut() {
        *first = n;
    }
    let mut len = 1;
    for (i, partition) in expected.iter().enumerate() {
        same!(parts.get(..len), Some(partition.as_slice()), "partition")?;
        let next = next_integer_partition(&mut parts, len).map_err(fail)?;
        if i + 1 == expected.len() {
            same!(next, None, "end")?;
        } else {
            len = next.ok_or_else(|| "partitions ended early".to_owned())?;
        }
    }
    Ok(())
}

fn prufer_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let edges: Vec<usize> = common::list(arg(row, 1)?)?;
    let code: Vec<usize> = common::list(row.value)?;
    let mut work = vec![0; n];
    let mut out = vec![usize::MAX; n.saturating_sub(2)];
    prufer_encode(n, &edges, &mut work, &mut out).map_err(fail)?;
    same!(&out, &code, "prufer_encode")?;
    let mut decoded = vec![0; 2 * n.saturating_sub(1)];
    prufer_decode(&code, &mut work, &mut decoded).map_err(fail)?;
    same!(edge_set(&decoded), edge_set(&edges), "prufer_decode")
}

fn rank_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    same!(rank(&p), Ok(num::<u128>(row.value)?), "rank")
}

fn unrank_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let mut out = vec![0; p.len()];
    unrank(num(row.value)?, &mut out).map_err(fail)?;
    same!(out, p, "unrank")
}

fn is_even_row(row: &common::Row) -> Result<(), String> {
    let p: Vec<usize> = common::list(arg(row, 0)?)?;
    let expected: u64 = num(row.value)?;
    same!(is_even(&p), Ok(expected % 2 == 0), "is_even")
}

fn combination_unrank_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let items: Vec<usize> = common::list(arg(row, 1)?)?;
    let mut out = vec![0; items.len()];
    combination_unrank(n, num(row.value)?, &mut out).map_err(fail)?;
    same!(out, items, "combination_unrank")
}

fn next_combination_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let mut items: Vec<usize> = common::list(arg(row, 1)?)?;
    let place: u128 = num(row.value)?;
    let more = next_combination(n, &mut items);
    same!(
        more,
        combination_rank(n, &items) == Ok(place + 1),
        "next_combination",
    )
}

fn gray_decode_row(row: &common::Row) -> Result<(), String> {
    same!(
        gray_decode(num(row.value)?),
        num::<u64>(arg(row, 0)?)?,
        "gray_decode",
    )
}

fn next_necklace_row(row: &common::Row) -> Result<(), String> {
    necklaces_row(row)
}

fn next_set_partition_row(row: &common::Row) -> Result<(), String> {
    let growth: Vec<usize> = common::list(arg(row, 0)?)?;
    let place: u128 = num(row.value)?;
    let mut next = growth;
    let more = next_set_partition(&mut next);
    same!(
        more,
        set_partition_rank(&next) == Ok(place + 1),
        "next_set_partition",
    )
}

fn set_partition_unrank_row(row: &common::Row) -> Result<(), String> {
    let growth: Vec<usize> = common::list(arg(row, 0)?)?;
    let mut out = vec![usize::MAX; growth.len()];
    set_partition_unrank(num(row.value)?, &mut out).map_err(fail)?;
    same!(out, growth, "set_partition_unrank")
}

fn prufer_decode_row(row: &common::Row) -> Result<(), String> {
    let n: usize = num(arg(row, 0)?)?;
    let edges: Vec<usize> = common::list(arg(row, 1)?)?;
    let code: Vec<usize> = common::list(row.value)?;
    let mut work = vec![0; n];
    let mut decoded = vec![0; 2 * n.saturating_sub(1)];
    prufer_decode(&code, &mut work, &mut decoded).map_err(fail)?;
    same!(edge_set(&decoded), edge_set(&edges), "prufer_decode")
}

/// Report name, fixture group, check. Sorted by report name.
const CHECKS: [(&str, &str, Check); 27] = [
    ("bracelet_count", "bracelet_count", bracelet_count_row),
    ("combination_rank", "combination_rank", combination_row),
    (
        "combination_unrank",
        "combination_rank",
        combination_unrank_row,
    ),
    ("compose", "compose", compose_row),
    ("cycle_type", "cycle_type", cycle_type_row),
    ("gray_decode", "gray_encode", gray_decode_row),
    ("gray_encode", "gray_encode", gray_row),
    (
        "integer_partitions",
        "integer_partitions",
        integer_partitions_row,
    ),
    ("inverse", "inverse", inverse_row),
    ("inversions", "inversions", inversions_row),
    ("is_even", "inversions", is_even_row),
    ("least_rotation", "least_rotation", least_rotation_row),
    ("necklace_count", "necklace_count", necklace_count_row),
    ("necklaces", "necklaces", necklaces_row),
    ("next_combination", "combination_rank", next_combination_row),
    (
        "next_integer_partition",
        "integer_partitions",
        integer_partitions_row,
    ),
    ("next_necklace", "necklaces", next_necklace_row),
    ("next_permutation", "next_permutation", next_perm),
    (
        "next_set_partition",
        "set_partition_rank",
        next_set_partition_row,
    ),
    ("order", "order", order_row),
    ("permutation_rank", "permutation_rank", permutation_rank),
    ("prufer_decode", "prufer_encode", prufer_decode_row),
    ("prufer_encode", "prufer_encode", prufer_row),
    ("rank", "permutation_rank", rank_row),
    (
        "set_partition_rank",
        "set_partition_rank",
        set_partition_row,
    ),
    (
        "set_partition_unrank",
        "set_partition_rank",
        set_partition_unrank_row,
    ),
    ("unrank", "permutation_rank", unrank_row),
];

fn main() -> Result<(), String> {
    let mut records = Vec::new();
    for (name, group, check) in CHECKS {
        let rows = common::rows(group)?;
        for row in &rows {
            check(row).map_err(|e| format!("{name} {:?}: {e}", row.args))?;
        }
        records.push(format!(
            "{{\"name\":\"{name}\",\"type\":\"exact\",\"rows\":{},\"error_rows\":0,\"worst\":0}}",
            rows.len()
        ));
    }
    let text = format!("[\n{}\n]\n", records.join(",\n"));
    match std::env::args().nth(1) {
        Some(path) => std::fs::write(path, text).map_err(|e| e.to_string()),
        None => std::io::stdout()
            .write_all(text.as_bytes())
            .map_err(|e| e.to_string()),
    }
}
