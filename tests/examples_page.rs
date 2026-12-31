//! The examples in `docs/pages/examples.md` run here. Each code block is the text of a file in
//! `tests/examples_page/`, and each output block is what that code prints.

use core::fmt::Write as _;
use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR"))).expect(path)
}

/// The text of the page block that follows `heading`, with fence `lang`.
fn block(page: &str, heading: &str, lang: &str) -> String {
    let (_, after) = page.split_once(heading).expect(heading);
    let (_, after) = after.split_once(&format!("```{lang}\n")).expect(lang);
    let (text, _) = after.split_once("```").expect("closing fence");
    text.to_string()
}

/// Compare the page with the source file and the captured output.
fn check(file: &str, heading: &str, out: &str) {
    let page = read("docs/pages/examples.md");
    let source = read(&format!("tests/{file}"));
    let inner = source.trim().trim_start_matches('{').trim_end_matches('}');
    let strip = |s: &str| {
        s.lines()
            .map(str::trim_start)
            .collect::<Vec<_>>()
            .join("\n")
            .trim()
            .to_string()
    };
    assert_eq!(
        strip(&block(&page, heading, "rust")),
        strip(inner),
        "code of {heading}"
    );
    assert_eq!(block(&page, heading, "text"), out, "output of {heading}");
}

#[test]
fn lottery_example() {
    let mut out = String::new();
    macro_rules! println {
        ($($arg:tt)*) => {
            writeln!(out, $($arg)*).unwrap()
        };
    }
    include!("examples_page/lottery.rs");
    check(
        "examples_page/lottery.rs",
        "## Number a lottery ticket",
        &out,
    );
}

#[test]
fn roster_example() {
    let mut out = String::new();
    macro_rules! println {
        ($($arg:tt)*) => {
            writeln!(out, $($arg)*).unwrap()
        };
    }
    include!("examples_page/roster.rs");
    check(
        "examples_page/roster.rs",
        "## Plan a night-shift roster",
        &out,
    );
}

#[test]
fn beads_example() {
    let mut out = String::new();
    macro_rules! println {
        ($($arg:tt)*) => {
            writeln!(out, $($arg)*).unwrap()
        };
    }
    include!("examples_page/beads.rs");
    check("examples_page/beads.rs", "## Count rings of beads", &out);
}
