//! The final names and fields of the Go module and the Ada crate.
//!
//! The gate also runs this test from the unpacked crate file, where the
//! folders go/ and ada/ are absent. Then the test prints a message and passes.
use std::fs;
use std::path::Path;

fn root() -> &'static Path {
    Path::new(env!("CARGO_MANIFEST_DIR"))
}

fn present(folder: &str) -> bool {
    let there = root().join(folder).is_dir();
    if !there {
        eprintln!("skipped: the folder {folder}/ is not in this package");
    }
    there
}

fn read(path: &str) -> String {
    fs::read_to_string(root().join(path)).expect(path)
}

#[test]
fn go_module_path_is_the_final_name() {
    if !present("go") {
        return;
    }
    let module = read("go/go.mod");
    assert!(
        module
            .lines()
            .any(|l| l == "module ricemath.com/combinatorics")
    );
    assert!(!module.lines().any(|l| l.starts_with("require ")));
}

#[test]
fn go_package_comment_is_in_doc_go() {
    if !present("go") {
        return;
    }
    let doc = read("go/doc.go");
    assert!(doc.contains("// Package combinatorics numbers, lists and counts"));
    assert!(doc.contains("docs/go.md"));
    assert!(doc.contains("package combinatorics\n"));
    let other = read("go/combinatorics.go");
    assert!(!other.contains("// Package combinatorics"));
}

#[test]
fn ada_crate_has_the_final_fields() {
    if !present("ada") {
        return;
    }
    let alire = read("ada/alire.toml");
    assert!(alire.contains("name = \"ricemath_combinatorics\"\n"));
    assert!(alire.contains("version = \"0.1.0\"\n"));
    assert!(alire.contains("authors = [\"Kevin J. Rice\"]\n"));
    assert!(alire.contains("licenses = \"MIT OR Apache-2.0\"\n"));
    assert!(alire.contains("website = \"https://ricemath.com/combinatorics\"\n"));
}
