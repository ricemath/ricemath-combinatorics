//! The platform workflow: the Alpine job finds the one `.crate` file with stars expanded, and the emulated job registers binfmt (version 8 or later) before its tests.
#![cfg(test)]
use std::fs;
use std::path::PathBuf;
use std::process::Command;

const WORKFLOW: &str = include_str!("../.github/workflows/platform-tests.yml");
const CRATE_NAME: &str = "ricemath-combinatorics";

/// The Alpine script lines from the `pkg_base=` line through the `.crate` count check, as written in the workflow.
fn alpine_find_block() -> String {
    let mut lines = Vec::new();
    let mut inside = false;
    for line in WORKFLOW.lines() {
        if !inside && line.contains("pkg_base=\"") {
            inside = true;
        }
        if inside {
            lines.push(line.trim_start().to_string());
            if line.contains("expected exactly one .crate file") {
                break;
            }
        }
    }
    lines.join("\n")
}

/// Runs the workflow block with `set -f` on, as the job has it after it splits `EXTRA_ARGS`, in a new folder with `files` `.crate` files.
fn run_find_block(label: &str, files: usize) -> std::process::ExitStatus {
    let dir: PathBuf =
        std::env::temp_dir().join(format!("platform-tests-{label}-{}", std::process::id()));
    let _ = fs::remove_dir_all(&dir);
    let package = dir.join("target").join("package");
    fs::create_dir_all(&package).expect("package folder");
    for index in 0..files {
        let name = format!("{CRATE_NAME}-0.1.{index}.crate");
        fs::write(package.join(name), b"x").expect("crate file");
    }
    let script = format!("set -eu\nset -f\n{}\n", alpine_find_block());
    let status = Command::new("sh")
        .arg("-c")
        .arg(&script)
        .current_dir(&dir)
        .env("CRATE_NAME", CRATE_NAME)
        .env_remove("CARGO_TARGET_DIR")
        .status()
        .expect("run sh");
    let _ = fs::remove_dir_all(&dir);
    status
}

#[test]
fn alpine_finds_exactly_one_crate_file_with_stars_expanded() {
    assert!(
        alpine_find_block().contains("set +f"),
        "the find block must turn globbing on"
    );
    assert_eq!(run_find_block("one", 1).code(), Some(0));
    assert_eq!(run_find_block("none", 0).code(), Some(1));
    assert_eq!(run_find_block("two", 2).code(), Some(1));
}

#[test]
fn emulated_job_registers_binfmt_before_its_tests() {
    let register = WORKFLOW
        .find("tonistiigi/binfmt --install all")
        .expect("binfmt install step");
    let tests = WORKFLOW
        .find("name: Test root package under cross and QEMU")
        .expect("emulated test step");
    assert!(
        register < tests,
        "the emulator step must come before the test step"
    );
    assert!(WORKFLOW.contains("docker run --rm --privileged tonistiigi/binfmt --version"));
}

#[test]
fn native_and_musl_jobs_build_c_library_before_workspace_tests() {
    let native = WORKFLOW.split("\n  musl:").next().expect("native job");
    let native_build = native
        .find("name: Build C library")
        .expect("native C library build");
    let native_test = native
        .find("name: Test host workspace")
        .expect("native workspace test");
    assert!(native_build < native_test);

    let musl = WORKFLOW.split("\n  musl:").nth(1).expect("musl job");
    let musl_build = musl
        .find("cargo build --release --locked -j 2 -p \"$C_LIBRARY_PACKAGE\"")
        .expect("musl C library build");
    let musl_test = musl
        .find("cargo test --release --locked -j 2 --workspace")
        .expect("musl workspace test");
    assert!(musl_build < musl_test);
}
