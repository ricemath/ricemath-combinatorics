//! The number-form lists cover every public module and give reasons for absent forms.

use std::path::Path;
use std::process::Command;
use std::{fs, path::PathBuf};

#[test]
fn every_module_has_complete_number_forms() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools").is_dir() || !root.join("docs/number-forms").is_dir() {
        eprintln!("number forms: repository inputs are absent from the crate package");
        return;
    }
    let output = Command::new("python3")
        .args(["-I", "tools/gen_number_forms.py", "--check", "--complete"])
        .current_dir(root)
        .output()
        .expect("number-form check starts");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(
        String::from_utf8_lossy(&output.stdout).contains("without a list: none"),
        "{}",
        String::from_utf8_lossy(&output.stdout)
    );
}

#[test]
fn check_rejects_new_functions_and_open_cells() {
    let here = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !here.join("tools").is_dir() {
        eprintln!("number forms: repository inputs are absent from the crate package");
        return;
    }
    let root = PathBuf::from(env!("CARGO_TARGET_TMPDIR")).join("number-forms-check");
    let _ = fs::remove_dir_all(&root);
    fs::create_dir_all(root.join("src")).unwrap();
    fs::create_dir_all(root.join("docs/number-forms")).unwrap();
    fs::create_dir_all(root.join("src/generated")).unwrap();
    fs::create_dir_all(root.join("tools")).unwrap();
    fs::copy(
        here.join("tools/gen_number_forms.py"),
        root.join("tools/gen_number_forms.py"),
    )
    .unwrap();
    let source = root.join("src/a.rs");
    fs::write(&source, "/// Example: `half(2.0)`\npub fn half(x: f64) -> Result<f64, Error> {}\n\npub fn half_u() {}\n").unwrap();
    let run = |args: &[&str]| {
        Command::new("python3")
            .arg("-I")
            .arg(root.join("tools/gen_number_forms.py"))
            .args(args)
            .output()
            .unwrap()
    };
    assert!(run(&["--write", "a"]).status.success());
    assert!(run(&["--join"]).status.success());
    let clean = run(&["--check", "--complete"]);
    assert!(
        clean.status.success(),
        "{}{}",
        String::from_utf8_lossy(&clean.stdout),
        String::from_utf8_lossy(&clean.stderr)
    );
    let text = fs::read_to_string(&source).unwrap();
    fs::write(
        &source,
        format!("{text}\npub fn twice(x: f64) -> f64 {{}}\n"),
    )
    .unwrap();
    let stale = run(&["--check", "--complete"]);
    assert!(!stale.status.success());
    let stale_text = format!(
        "{}{}",
        String::from_utf8_lossy(&stale.stdout),
        String::from_utf8_lossy(&stale.stderr)
    );
    assert!(stale_text.contains("a.tsv: is old"), "{stale_text}");
    assert!(run(&["--write", "a"]).status.success());
    assert!(run(&["--join"]).status.success());
    let incomplete = run(&["--check", "--complete"]);
    assert!(!incomplete.status.success());
    let incomplete_text = format!(
        "{}{}",
        String::from_utf8_lossy(&incomplete.stdout),
        String::from_utf8_lossy(&incomplete.stderr)
    );
    assert!(
        incomplete_text.contains("twice: replace the `?`"),
        "{incomplete_text}"
    );
    let _ = fs::remove_dir_all(root);
}
