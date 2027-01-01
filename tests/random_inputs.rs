//! The random input tool must replay cases and fail on bad results.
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
