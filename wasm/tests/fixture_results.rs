//! The fixture results program: the count, the line format, the exceptions and repeatable output.

#[path = "../examples/fixture_results.rs"]
mod program;

use std::process::ExitCode;

/// Keeps the entry point of the program in use in this test.
const _: fn() -> ExitCode = program::main;

/// The number of data rows in the fixture file.
fn fixture_rows() -> usize {
    include_str!("../../tests/fixtures/values.tsv")
        .lines()
        .skip(2)
        .filter(|line| !line.is_empty())
        .count()
}

/// The text of one run, which must have no failure.
fn report() -> String {
    let run = program::render();
    assert!(run.failures.is_empty(), "{:?}", run.failures);
    run.text
}

#[test]
fn lines_plus_exceptions_equal_fixture_rows() {
    let text = report();
    let lines = text.lines().filter(|l| l.starts_with("R\t")).count();
    assert_eq!(lines + program::EXCEPTIONS.len(), fixture_rows());
    let last = text.lines().last().unwrap();
    assert_eq!(last, format!("END {lines}"));
    assert_eq!(text.lines().filter(|l| l.starts_with("END")).count(), 1);
}

#[test]
fn the_exception_list_is_exact() {
    let expected: [(&str, &str); 0] = [];
    assert_eq!(program::EXCEPTIONS, expected);
}

#[test]
fn two_runs_give_equal_text() {
    assert_eq!(report(), report());
}

#[test]
fn every_line_has_eight_fields() {
    let text = report();
    for line in text.lines().filter(|l| l.starts_with("R\t")) {
        let fields: Vec<&str> = line.split('\t').collect();
        assert_eq!(fields.len(), 8, "{line}");
        assert!(fields.iter().all(|f| !f.is_empty()), "{line}");
        assert_eq!(fields[1], "text");
        assert!(fields[2].parse::<usize>().is_ok(), "{line}");
        assert!(fields[3].contains(':'), "{line}");
        assert_eq!(fields[6], "0");
        assert_eq!(fields[7], "-");
    }
}

#[test]
fn known_lines_have_the_documented_form() {
    let text = report();
    assert!(
        text.lines()
            .any(|l| l.contains("\tgray_encode:") && l.ends_with("\ti3\t0\t-"))
    );
    assert!(text.lines().any(|l| l.contains("\tn4,i0,i1,i0,i2\ti7\t")));
}
