//! The review gate: `tools/gate_scope.py` passes its own self-test against `tools/gate.sh`.
use std::path::Path;
use std::process::Command;

#[test]
fn gate_scope_self_test_passes() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let script = root.join("tools/gate_scope.py");
    if !script.is_file() {
        eprintln!("skipped: tools/gate_scope.py is not in this package");
        return;
    }
    let Ok(output) = Command::new("python3")
        .args(["-I", "tools/gate_scope.py", "--self-test"])
        .current_dir(root)
        .output()
    else {
        eprintln!("skipped: python3 is not installed");
        return;
    };
    let text = String::from_utf8_lossy(&output.stdout);
    assert!(output.status.success(), "self-test failed:\n{text}");
    assert!(text.contains("gate_scope self-test: ok"), "{text}");
}
