//! Missing gate prerequisites must fail before a check can be omitted.
use std::fs;
use std::path::Path;
use std::process::Command;

#[cfg(test)]
fn gate_text() -> Option<String> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools/gate.sh");
    if !path.is_file() && std::env::var("RICEMATH_REPO_TESTS").as_deref() != Ok("1") {
        return None;
    }
    Some(fs::read_to_string(path).expect("repository gate"))
}

#[cfg(test)]
fn check_tools(setup: &str, tools: &[&str], code: i32, missing: &[&str]) {
    let Some(gate) = gate_text() else { return };
    let function = gate
        .split_once("require_tools() {")
        .expect("preflight function")
        .1;
    let body = function.split_once("\n}\n").expect("function end").0;
    let script = format!("set -eu\nrequire_tools() {{{body}\n}}\n{setup}\nrequire_tools \"$@\"\n");
    let output = Command::new("/bin/bash")
        .args(["-c", &script, "gate-tools"])
        .args(tools)
        .env_clear()
        .env("PATH", "/nonexistent-gate-tools")
        .output()
        .expect("bash preflight");
    let text = String::from_utf8_lossy(&output.stderr);
    assert_eq!(output.status.code(), Some(code), "{text}");
    for name in missing {
        assert!(text.contains(&format!("MISSING TOOL: {name}\n")), "{text}");
    }
    if missing.is_empty() {
        assert!(text.is_empty(), "{text}");
    }
}

#[test]
fn gate_tools_missing_commands_are_reported_together() {
    check_tools("", &["cargo", "python3"], 1, &["cargo", "python3"]);
}

#[test]
fn gate_tools_installed_commands_pass() {
    check_tools("", &["printf", "test"], 0, &[]);
}

#[test]
fn gate_tools_missing_targets_and_modules_fail() {
    check_tools(
        "rustup() { printf '%s\\n' wasm32-unknown-unknown; }\nperl() { return 1; }\nRscript() { return 1; }\nJS_TOOLS=/nonexistent-gate-js",
        &[
            "rust-target:thumbv7em-none-eabihf",
            "perl-module:Test2::V0",
            "r-module:testthat",
            "js-module:@types/node",
        ],
        1,
        &[
            "rust-target:thumbv7em-none-eabihf",
            "perl-module:Test2::V0",
            "r-module:testthat",
            "js-module:@types/node",
        ],
    );
}

#[test]
fn gate_tools_installed_targets_and_modules_pass() {
    check_tools(
        "rustup() { printf '%s\\n' wasm32-unknown-unknown; }\nperl() { return 0; }\nRscript() { return 0; }",
        &[
            "rust-target:wasm32-unknown-unknown",
            "perl-module:Test2::V0",
            "r-module:testthat",
        ],
        0,
        &[],
    );
}

#[test]
fn gate_tools_gate_stops_at_preflight_on_an_empty_path() {
    let Some(gate) = gate_text() else { return };
    let prefix = gate
        .split_once("\n# A review")
        .expect("preflight before review")
        .0;
    let output = Command::new("/bin/bash")
        .args(["-c", prefix])
        .env_clear()
        .env("PATH", "/nonexistent-gate-tools")
        .env("HOME", "/nonexistent-gate-home")
        .output()
        .expect("gate preflight");
    let text = String::from_utf8_lossy(&output.stderr);
    assert_eq!(output.status.code(), Some(1), "{text}");
    assert!(text.contains("MISSING TOOL: cargo\n"), "{text}");
    assert!(text.contains("MISSING TOOL: python3\n"), "{text}");
    assert!(!text.contains("command not found"), "{text}");
}

#[test]
fn gate_tools_gate_scripts_do_not_skip_missing_tools() {
    let Some(gate) = gate_text() else { return };
    assert!(!gate.contains("SKIPPED:"));
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    for path in [
        "kotlin/gate.sh",
        "php/gate.sh",
        "swift/gate.sh",
        "vb/gate.sh",
    ] {
        let text = fs::read_to_string(root.join(path)).expect("called gate script");
        assert!(!text.contains("SKIPPED:"), "{path}");
        assert!(text.contains("MISSING TOOL:"), "{path}");
    }
    assert!(gate.contains("export RICEMATH_REPO_TESTS=1"));
    assert!(gate.trim_end().ends_with("printf '\\nGATE GREEN\\n'"));
}

#[test]
fn gate_tools_one_missing_command_fails() {
    check_tools("", &["printf", "cargo", "test"], 1, &["cargo"]);
}

#[test]
fn gate_tools_called_scripts_fail_on_missing_primary_tool() {
    let Some(_) = gate_text() else { return };
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    for (path, marker, tool) in [
        ("kotlin/gate.sh", "KOTLIN_HOME=", "kotlinc"),
        ("php/gate.sh", "cd ", "php"),
        ("swift/gate.sh", "cargo build", "swift"),
        ("vb/gate.sh", "cargo build", "dotnet"),
    ] {
        let text = fs::read_to_string(root.join(path)).expect("called gate script");
        let prefix = text.split_once(marker).expect("build boundary").0;
        let script = format!("dirname() {{ printf '.'; }}\nreadlink() {{ printf '.'; }}\n{prefix}");
        let output = Command::new("/bin/bash")
            .args(["-c", &script])
            .env_clear()
            .env("PATH", "/nonexistent-gate-tools")
            .output()
            .expect("called script prerequisite check");
        let stderr = String::from_utf8_lossy(&output.stderr);
        assert_eq!(output.status.code(), Some(1), "{path}: {stderr}");
        assert!(
            stderr.contains(&format!("MISSING TOOL: {tool}")),
            "{path}: {stderr}"
        );
    }
}

#[test]
fn gate_tools_lint_checker_requires_ruff() {
    let Some(_) = gate_text() else { return };
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let script = "import runpy; m = runpy.run_path('tools/lint/check_lints.py'); errors = m['check_python'](m['Path']('.')); assert not errors, errors";
    let python = std::env::var_os("PATH")
        .and_then(|path| {
            std::env::split_paths(&path)
                .map(|dir| dir.join("python3"))
                .find(|path| path.is_file())
        })
        .expect("MISSING TOOL: python3");
    let output = Command::new(python)
        .args(["-I", "-c", script])
        .current_dir(root)
        .env("PATH", "/nonexistent-gate-tools")
        .output()
        .expect("Python lint checker");
    let text = String::from_utf8_lossy(&output.stderr);
    assert!(!output.status.success(), "checker passed without Ruff");
    assert!(text.contains("MISSING TOOL: ruff"), "{text}");
}
