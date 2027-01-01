//! The random input tool must replay cases and fail on bad results.
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;

#[cfg(test)]
fn random_inputs_root() -> Option<PathBuf> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    if !root.join("tools/random_check.py").is_file()
        && std::env::var("RICEMATH_REPO_TESTS").as_deref() != Ok("1")
    {
        return None;
    }
    Some(root.to_path_buf())
}

#[test]
fn random_input_contract() {
    let Some(root) = random_inputs_root() else {
        return;
    };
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
    let Some(root) = random_inputs_root() else {
        return;
    };
    for path in [
        "tools/gate.d/40-random-inputs.sh",
        "tools/gate.d/41-random-reference.sh",
    ] {
        let part = fs::read_to_string(root.join(path)).expect("random gate part");
        let script = format!(
            "require_tools() {{ command -v \"$1\" >/dev/null || {{ printf 'MISSING TOOL: %s\\n' \"$1\" >&2; return 1; }}; }}\n{part}"
        );
        let output = Command::new("/bin/bash")
            .args(["-c", &script])
            .env_clear()
            .env("PATH", "/nonexistent-random-tools")
            .current_dir(&root)
            .output()
            .expect("random gate preflight");
        assert_eq!(output.status.code(), Some(1));
        assert!(String::from_utf8_lossy(&output.stderr).contains("MISSING TOOL: python3"));
    }
}

#[test]
fn reference_gate_uses_available_helpers_and_checks_complete_coverage() {
    let Some(root) = random_inputs_root() else {
        return;
    };
    let part = fs::read_to_string(root.join("tools/gate.d/41-random-reference.sh"))
        .expect("reference gate part");
    let script = format!(
        r#"set -eu
require_tools() {{ test "$*" = python3; }}
step() {{ :; }}
python3() {{
  test "$*" = '-I tools/random_check.py --reference --complete'
  printf 'reference command reached\n'
}}
(
{part}
)"#
    );
    let output = Command::new("/bin/bash")
        .args(["-c", &script])
        .current_dir(root)
        .output()
        .expect("reference gate integration");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(output.stdout, b"reference command reached\n");
}

#[test]
fn random_inputs_gate_rejects_empty_table() {
    let Some(root) = random_inputs_root() else {
        return;
    };
    let folder = root.join("target/random-input-empty-table");
    fs::create_dir_all(&folder).expect("empty table test folder");
    let part = fs::read_to_string(root.join("tools/gate.d/40-random-inputs.sh"))
        .expect("random gate part");
    let script = format!(
        r#"set -eu
require_tools() {{ command -v "$1" >/dev/null; }}
step() {{ :; }}
mktemp() {{ printf '%s' "$PWD/target/random-input-empty-table"; }}
python3() {{
  case "$*" in
    *--self-test*) return 0 ;;
    *--table*) printf '# seed 1\n' > "${{@: -1}}" ;;
    *) command python3 "$@" ;;
  esac
}}
{part}"#
    );
    let output = Command::new("/bin/bash")
        .args(["-c", &script])
        .current_dir(root)
        .output()
        .expect("random gate empty table check");
    assert!(!output.status.success());
    assert!(String::from_utf8_lossy(&output.stderr).contains("random table has no case"));
}

#[test]
fn reference_mode_is_repeatable_and_complete() {
    let Some(root) = random_inputs_root() else {
        return;
    };
    let run = || {
        Command::new("python3")
            .args([
                "-I",
                "tools/random_check.py",
                "--reference",
                "--complete",
                "--count",
                "20",
            ])
            .env("RICEMATH_RANDOM_SEED", "41")
            .current_dir(&root)
            .output()
            .expect("reference run")
    };
    let first = run();
    let text = String::from_utf8_lossy(&first.stdout).to_string();
    if text.contains("MISSING TOOL: mpmath") {
        assert_eq!(first.status.code(), Some(1));
        return;
    }
    if !root
        .join("target/release/libricemath_combinatorics_capi.so")
        .is_file()
        && std::env::var("RICEMATH_COMBINATORICS_LIB").is_err()
    {
        return;
    }
    assert!(first.status.success(), "{text}");
    assert!(text.contains("reference: 2 functions, none: 0, no line: 0, open findings: 0"));
    assert_eq!(run().stdout, first.stdout);
}

#[test]
fn oracle_program_writes_no_file_when_imported() {
    let Some(root) = random_inputs_root() else {
        return;
    };
    let before = fs::read(root.join("tests/fixtures/values.tsv")).expect("table");
    let code = "import importlib.util as u, sys; \
        s = u.spec_from_file_location('g', 'tools/oracle/gen_fixtures.py'); \
        m = u.module_from_spec(s); s.loader.exec_module(m); \
        assert m.gray_decode(m.gray_encode(12345)) == 12345";
    let output = Command::new("python3")
        .args(["-I", "-c", code])
        .current_dir(&root)
        .output()
        .expect("import oracle");
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
    assert_eq!(
        fs::read(root.join("tests/fixtures/values.tsv")).expect("table"),
        before
    );
}

#[test]
fn reference_oracle_matches_fixture_manifest() {
    let Some(root) = random_inputs_root() else {
        return;
    };
    let output = Command::new("python3")
        .args(["-I", "tools/check_fixtures.py"])
        .current_dir(root)
        .output()
        .expect("fixture manifest check");
    assert!(
        output.status.success(),
        "{}{}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
    assert!(String::from_utf8_lossy(&output.stdout).contains("fixtures: OK"));
}
