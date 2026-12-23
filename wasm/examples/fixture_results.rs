//! Prints the results of the Rust core for every row of `tests/fixtures/values.tsv`.
//!
//! Run from the repository root:
//! `cargo run --offline --locked --quiet -p ricemath-combinatorics-wasm --example fixture_results`
//!
//! Each line has fields separated by tabs:
//!
//! ```text
//! R  type  function-number  name:case  arguments  results  status  detail
//! ```
//!
//! - `type` is `f64`, `f32`, or `text` for a function with text or integers only. Every function
//!   of the fixture file works with integers, so every line has the type `text`.
//! - `function-number` is the position of the function name in the sorted list of the function
//!   names of the fixture file, from 0.
//! - `name:case` is the function name, a colon, and the line number of the fixture row (the
//!   fixture file has no case names). The first line of the file is line 1.
//! - `arguments` and `results` are lists separated by commas. A floating-point number is its
//!   bits as 16 (`f64`) or 8 (`f32`) hexadecimal digits. An integer is `i` and its decimal digits.
//!   A text is `t` and its UTF-8 bytes as hexadecimal digits. A complex number is two numbers.
//!   An empty list is `-`. A slice is `n` and its length, then its elements. A result that is a
//!   list of slices is `n` and the number of slices, then each slice.
//! - `status` is the C status number (0 is success). `detail` is the name of the detail field that
//!   the C function sets (`name` or `function`), or `-`. On an error the results are `-`.
//!
//! The last line is `END` and the number of `R` lines. Every fixture row gives one `R` line,
//! except the rows named in `EXCEPTIONS`. Each result is compared with the fixture value; the
//! program ends with a failure status when one differs. The output has no random number, no
//! time and no path.

use ricemath_combinatorics as rc;
use ricemath_combinatorics::Error;
use std::collections::BTreeSet;
use std::io::Write as _;
use std::process::ExitCode;

/// The fixture rows that no public Rust function can run: the exact function name and the reason.
/// The list is empty: every function of the fixture file has a public Rust function.
pub(crate) const EXCEPTIONS: [(&str, &str); 0] = [];

/// The text of the fixture file.
const FIXTURES: &str = include_str!("../../tests/fixtures/values.tsv");

/// The text of one run.
#[derive(Debug)]
pub(crate) struct Run {
    /// The lines, the last line is `END`.
    pub(crate) text: String,
    /// One message for each result that differs from its fixture value.
    pub(crate) failures: Vec<String>,
}

/// An argument of a function.
enum Arg {
    Int(u64),
    Slice(Vec<usize>),
}

/// A result of a function.
enum Out {
    Int(u128),
    List(Vec<usize>),
    Lists(Vec<Vec<usize>>),
}

fn join<T: ToString>(items: &[T], sep: &str) -> String {
    items
        .iter()
        .map(ToString::to_string)
        .collect::<Vec<_>>()
        .join(sep)
}

impl Out {
    /// The value in the notation of the fixture file.
    fn fixture(&self) -> String {
        match self {
            Self::Int(v) => v.to_string(),
            Self::List(l) => join(l, ","),
            Self::Lists(ls) => ls
                .iter()
                .map(|l| join(l, ","))
                .collect::<Vec<_>>()
                .join("|"),
        }
    }

    /// The value as a list of the results file.
    fn field(&self) -> String {
        match self {
            Self::Int(v) => format!("i{v}"),
            Self::List(l) => slice_field(l),
            Self::Lists(ls) => {
                let mut parts = vec![format!("n{}", ls.len())];
                parts.extend(ls.iter().map(|l| slice_field(l)));
                parts.join(",")
            }
        }
    }
}

fn slice_field(items: &[usize]) -> String {
    let mut parts = vec![format!("n{}", items.len())];
    parts.extend(items.iter().map(|v| format!("i{v}")));
    parts.join(",")
}

impl Arg {
    fn field(&self) -> String {
        match self {
            Self::Int(v) => format!("i{v}"),
            Self::Slice(l) => slice_field(l),
        }
    }

    fn int(&self) -> Result<u64, String> {
        match self {
            Self::Int(v) => Ok(*v),
            Self::Slice(_) => Err("an integer was expected".to_owned()),
        }
    }

    fn size(&self) -> Result<usize, String> {
        usize::try_from(self.int()?).map_err(|e| e.to_string())
    }

    fn slice(&self) -> Result<&[usize], String> {
        match self {
            Self::Slice(l) => Ok(l),
            Self::Int(_) => Err("a slice was expected".to_owned()),
        }
    }
}

/// The kinds of the arguments of a function: `I` for an integer, `L` for a slice.
fn kinds(name: &str) -> Result<&'static str, String> {
    Ok(match name {
        "bracelet_count" | "necklace_count" | "necklaces" => "II",
        "combination_rank" | "prufer_encode" => "IL",
        "compose" => "LL",
        "gray_encode" | "integer_partitions" => "I",
        "cycle_type" | "inverse" | "inversions" | "least_rotation" | "next_permutation"
        | "order" | "permutation_rank" | "set_partition_rank" => "L",
        _ => return Err(format!("no public function is known for {name}")),
    })
}

fn parse_arg(kind: char, text: &str) -> Result<Arg, String> {
    if kind == 'I' {
        return text
            .parse()
            .map(Arg::Int)
            .map_err(|e| format!("{text}: {e}"));
    }
    let items = text.split(',').filter(|t| !t.is_empty());
    let parsed: Result<Vec<usize>, _> = items.map(str::parse).collect();
    parsed.map(Arg::Slice).map_err(|e| format!("{text}: {e}"))
}

fn parse_args(name: &str, cell: &str) -> Result<Vec<Arg>, String> {
    let wanted = kinds(name)?;
    let texts: Vec<&str> = cell.split(';').collect();
    if texts.len() != wanted.len() {
        return Err(format!(
            "{name}: {} arguments, {} expected",
            texts.len(),
            wanted.len()
        ));
    }
    wanted
        .chars()
        .zip(texts)
        .map(|(k, t)| parse_arg(k, t))
        .collect()
}

fn at(args: &[Arg], i: usize) -> Result<&Arg, String> {
    args.get(i)
        .ok_or_else(|| format!("argument {i} is missing"))
}

fn list_out(
    len: usize,
    run: impl FnOnce(&mut [usize]) -> Result<usize, Error>,
) -> Result<Out, Error> {
    let mut out = vec![0; len];
    let count = run(&mut out)?;
    Ok(Out::List(
        out.get(..count).map(<[usize]>::to_vec).unwrap_or_default(),
    ))
}

fn integer_partitions(n: usize) -> Result<Out, Error> {
    let mut parts = vec![0; n];
    if let Some(first) = parts.first_mut() {
        *first = n;
    }
    let mut len = usize::from(n != 0);
    let mut all = Vec::new();
    loop {
        all.push(parts.get(..len).map(<[usize]>::to_vec).unwrap_or_default());
        match rc::next_integer_partition(&mut parts, len)? {
            Some(next) => len = next,
            None => return Ok(Out::Lists(all)),
        }
    }
}

fn necklaces(n: usize, k: usize) -> Result<Out, Error> {
    let mut items = vec![0; n];
    let mut all = vec![items.clone()];
    while rc::next_necklace(k, &mut items)? {
        all.push(items.clone());
    }
    Ok(Out::Lists(all))
}

fn next_permutations(start: &[usize]) -> Out {
    let mut items = start.to_vec();
    let mut all = vec![items.clone()];
    while rc::permutation::next_permutation(&mut items) {
        all.push(items.clone());
    }
    Out::Lists(all)
}

fn prufer(n: usize, edges: &[usize]) -> Result<Out, Error> {
    let mut work = vec![0; n];
    let mut out = vec![0; n.saturating_sub(2)];
    rc::prufer_encode(n, edges, &mut work, &mut out)?;
    Ok(Out::List(out))
}

/// Calls the public function of a row. The outer error is a fault of the row, the inner one is
/// the error of the function.
fn call(name: &str, args: &[Arg]) -> Result<Result<Out, Error>, String> {
    let first = at(args, 0)?;
    Ok(match name {
        "bracelet_count" => rc::bracelet_count(first.size()?, at(args, 1)?.size()?).map(Out::Int),
        "necklace_count" => rc::necklace_count(first.size()?, at(args, 1)?.size()?).map(Out::Int),
        "necklaces" => necklaces(first.size()?, at(args, 1)?.size()?),
        "combination_rank" => {
            rc::combination::combination_rank(first.size()?, at(args, 1)?.slice()?).map(Out::Int)
        }
        "prufer_encode" => prufer(first.size()?, at(args, 1)?.slice()?),
        "compose" => {
            let (p, q) = (first.slice()?, at(args, 1)?.slice()?);
            list_out(p.len(), |out| {
                rc::arithmetic::compose(p, q, out).map(|()| p.len())
            })
        }
        "cycle_type" => {
            let p = first.slice()?;
            list_out(p.len(), |out| rc::arithmetic::cycle_type(p, out))
        }
        "inverse" => {
            let p = first.slice()?;
            list_out(p.len(), |out| {
                rc::arithmetic::inverse(p, out).map(|()| p.len())
            })
        }
        "gray_encode" => Ok(Out::Int(u128::from(rc::gray::gray_encode(first.int()?)))),
        "integer_partitions" => integer_partitions(first.size()?),
        "inversions" => rc::arithmetic::inversions(first.slice()?).map(|v| Out::Int(u128::from(v))),
        "least_rotation" => Ok(Out::Int(rc::least_rotation(first.slice()?) as u128)),
        "next_permutation" => Ok(next_permutations(first.slice()?)),
        "order" => rc::arithmetic::order(first.slice()?).map(Out::Int),
        "permutation_rank" => rc::permutation::rank(first.slice()?).map(Out::Int),
        "set_partition_rank" => rc::set_partition_rank(first.slice()?).map(Out::Int),
        _ => return Err(format!("no public function is known for {name}")),
    })
}

/// The C status number and the detail field of an error.
fn status(error: &Error) -> (u8, &'static str) {
    match error {
        Error::InvalidInput { .. } => (1, "name"),
        Error::Length { .. } => (2, "name"),
        Error::Overflow { .. } => (3, "function"),
        _ => (5, "-"),
    }
}

/// The fields of the results file for one fixture row, and a message when the result differs.
fn line(number: usize, index: usize, text: &str) -> Result<(String, Option<String>), String> {
    let cells: Vec<&str> = text.split('\t').collect();
    let [name, args, error, value, _scale] = cells[..] else {
        return Err(format!("line {number}: five fields were expected"));
    };
    let parsed = parse_args(name, args)?;
    let shown = parsed.iter().map(Arg::field).collect::<Vec<_>>().join(",");
    let (results, code, detail, difference) = match call(name, &parsed)? {
        Ok(out) => {
            let same = error.is_empty() && out.fixture() == value;
            (
                out.field(),
                0,
                "-",
                (!same).then(|| format!("{name}:{number}: {}", out.fixture())),
            )
        }
        Err(e) => {
            let (code, detail) = status(&e);
            (
                "-".to_owned(),
                code,
                detail,
                error.is_empty().then(|| format!("{name}:{number}: {e}")),
            )
        }
    };
    let fields = [
        "R",
        "text",
        &index.to_string(),
        &format!("{name}:{number}"),
        &shown,
        &results,
    ];
    Ok((
        format!("{}\t{code}\t{detail}", fields.join("\t")),
        difference,
    ))
}

/// Runs every fixture row.
pub(crate) fn render() -> Run {
    let rows: Vec<(usize, &str)> = FIXTURES
        .lines()
        .enumerate()
        .skip(2)
        .map(|(i, l)| (i + 1, l))
        .filter(|r| !r.1.is_empty())
        .collect();
    let names: BTreeSet<&str> = rows.iter().filter_map(|r| r.1.split('\t').next()).collect();
    let names: Vec<&str> = names.into_iter().collect();
    let mut run = Run {
        text: String::new(),
        failures: Vec::new(),
    };
    let mut count = 0_usize;
    for (number, text) in rows {
        let name = text.split('\t').next().unwrap_or_default();
        if EXCEPTIONS.iter().any(|(listed, _)| *listed == name) {
            continue;
        }
        let index = names.iter().position(|n| *n == name).unwrap_or_default();
        match line(number, index, text) {
            Ok((fields, difference)) => {
                run.text.push_str(&fields);
                run.text.push('\n');
                count += 1;
                run.failures.extend(difference);
            }
            Err(message) => run.failures.push(message),
        }
    }
    run.text += &["END ", &count.to_string(), "\n"].concat();
    run
}

/// Prints the results file. The status is a failure when a result differs from the fixture.
pub(crate) fn main() -> ExitCode {
    let run = render();
    let wrote = std::io::stdout().write_all(run.text.as_bytes());
    let mut stderr = std::io::stderr();
    for failure in &run.failures {
        // A failed write to the error stream cannot be reported anywhere else.
        drop(writeln!(stderr, "fixture_results: {failure}"));
    }
    if wrote.is_ok() && run.failures.is_empty() {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}
