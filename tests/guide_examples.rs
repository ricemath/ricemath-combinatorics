//! The examples in `docs/guide/` run here. Each Rust block is the text of a file in
//! `tests/guide_examples/`, and each output block is what that code prints.
//! The unpacked crate has no `docs/guide/` folder: then the test prints a message and passes.

use core::fmt::Write as _;
use std::fs;
use std::path::PathBuf;

fn root() -> PathBuf {
    PathBuf::from(env!("CARGO_MANIFEST_DIR"))
}

/// The text of the first block with fence `lang`, or `None`.
fn block(page: &str, lang: &str) -> Option<String> {
    let (_, after) = page.split_once(&format!("```{lang}\n"))?;
    let (text, _) = after.split_once("```")?;
    Some(text.to_string())
}

fn strip(s: &str) -> String {
    s.lines()
        .map(str::trim_start)
        .collect::<Vec<_>>()
        .join("\n")
        .trim()
        .to_string()
}

/// Compare one guide with its source file and the captured output.
fn check(name: &str, out: &str) {
    let guide = root().join("docs/guide");
    if !guide.is_dir() {
        std::println!("no docs/guide/ folder here: guide check skipped");
        return;
    }
    let page = fs::read_to_string(guide.join(format!("{name}.md"))).expect(name);
    let source =
        fs::read_to_string(root().join(format!("tests/guide_examples/{name}.rs"))).expect(name);
    let inner = source.trim().trim_start_matches('{').trim_end_matches('}');
    assert_eq!(
        strip(&block(&page, "rust").expect("rust block")),
        strip(inner),
        "code of {name}"
    );
    assert_eq!(
        block(&page, "text").expect("text block"),
        out,
        "output of {name}"
    );
    for part in [
        "\n## Inputs",
        "\n## Errors",
        "\n## Pitfalls",
        "\n## Related",
        "\n## Python",
    ] {
        assert!(page.contains(part), "{name}: missing {part}");
    }
    let py = block(&page, "python").expect("python block");
    let api = root().join("python/pyrmathcombinatorics/__init__.py");
    if let Ok(api) = fs::read_to_string(api) {
        for call in py.split("rc.").skip(1) {
            let func = call.split('(').next().unwrap_or("");
            assert!(
                api.contains(&format!("def {func}(")),
                "{name}: no {func} in Python"
            );
        }
    }
}

macro_rules! guide {
    ($d:tt $test:ident, $name:literal) => {
        #[test]
        fn $test() {
            let mut out = String::new();
            macro_rules! println {
                                ($d($d arg:tt)*) => {
                                    writeln!(out, $d($d arg)*).unwrap()
                                };
                            }
            include!(concat!("guide_examples/", $name, ".rs"));
            check($name, &out);
        }
    };
}

guide!($ permutation_rank, "rank-and-unrank-a-permutation");
guide!($ permutation_list, "list-every-ordering-of-items");
guide!($ subset_rank, "number-the-subsets-of-a-set");
guide!($ ring_count, "count-rings-of-beads");
guide!($ gray_code, "convert-a-number-to-a-gray-code");
guide!($ tree_code, "store-a-tree-as-a-short-code");

#[test]
fn index_links_the_guides() {
    let guide = root().join("docs/guide");
    if !guide.is_dir() {
        std::println!("no docs/guide/ folder here: index check skipped");
        return;
    }
    let index = fs::read_to_string(guide.join("index.md")).expect("index.md");
    let mut found = 0;
    for entry in fs::read_dir(&guide).expect("docs/guide") {
        let name = entry
            .expect("entry")
            .file_name()
            .to_string_lossy()
            .into_owned();
        if name != "index.md" && name.rsplit_once('.').is_some_and(|(_, e)| e == "md") {
            assert!(index.contains(&format!("({name})")), "index lacks {name}");
            found += 1;
        }
    }
    assert!((4..=8).contains(&found), "{found} guides");
    assert!(index.contains("## Which function do I need?"));
}
