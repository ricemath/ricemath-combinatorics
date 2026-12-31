//! The number-form lists cover every public module and give reasons for absent forms.

use std::path::Path;
use std::process::Command;

#[test]
fn every_module_has_complete_number_forms() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools").is_dir() || !root.join("docs/number-forms").is_dir() {
        eprintln!("number forms: repository inputs are absent from the crate package");
        return;
    }
    let output = Command::new("python3")
        .args(["-I", "tools/gen_number_forms.py", "--check"])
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
