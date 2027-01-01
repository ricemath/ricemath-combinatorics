//! The random input tool must replay cases and fail on bad results.
use std::fs;
use std::path::Path;
use std::process::Command;

#[test]
fn random_input_contract() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools/random_check.py").is_file()
        && std::env::var("RICEMATH_REPO_TESTS").as_deref() != Ok("1")
    {
        return;
    }
    let output = Command::new("python3")
        .args(["-I", "tools/random_check.py", "--self-test"])
        .current_dir(root)
        .output()
        .expect("random input self-test");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(String::from_utf8_lossy(&output.stdout).contains("random check: self-test passed"));
}

#[test]
fn random_inputs_gate_requires_python() {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let part = fs::read_to_string(root.join("tools/gate.d/40-random-inputs.sh"))
        .expect("random gate part");
    let script = format!(
        "require_tools() {{ command -v \"$1\" >/dev/null || {{ printf 'MISSING TOOL: %s\\n' \"$1\" >&2; return 1; }}; }}\n{part}"
    );
    let output = Command::new("/bin/bash")
        .args(["-c", &script])
        .env_clear()
        .env("PATH", "/nonexistent-random-tools")
        .current_dir(root)
        .output()
        .expect("random gate preflight");
    assert_eq!(output.status.code(), Some(1));
    assert!(String::from_utf8_lossy(&output.stderr).contains("MISSING TOOL: python3"));
}
