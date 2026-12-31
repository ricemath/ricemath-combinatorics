#![cfg(unix)]

//! tools/lint.sh in a temporary git repository with two language folders and a false linter on its own PATH.
//! The crate package has no tools/ folder: then each test prints a message and passes.
use std::fs;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Output};

#[cfg(test)]
fn script() -> Option<PathBuf> {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("tools");
    if !path.is_dir() {
        assert_ne!(
            std::env::var("RICEMATH_REPO_TESTS").as_deref(),
            Ok("1"),
            "repository gate requires tools/"
        );
        println!("no tools/ folder (unpacked package): test skipped");
        return None;
    }
    let file = path.join("lint.sh");
    assert!(file.is_file(), "tools/ exists but tools/lint.sh is absent");
    Some(file)
}

#[cfg(test)]
fn which(tool: &str) -> Option<PathBuf> {
    let path = std::env::var_os("PATH")?;
    std::env::split_paths(&path)
        .map(|dir| dir.join(tool))
        .find(|candidate| candidate.is_file())
}

struct Fixture {
    root: PathBuf,
    bin: PathBuf,
}

impl Fixture {
    fn new(name: &str, with_javac: bool) -> Option<Fixture> {
        let script = script()?;
        if which("git").is_none() {
            assert_ne!(
                std::env::var("RICEMATH_REPO_TESTS").as_deref(),
                Ok("1"),
                "MISSING TOOL: git"
            );
            return None;
        }
        let root = std::env::temp_dir().join(format!("lint_script_{}_{name}", std::process::id()));
        let _ = fs::remove_dir_all(&root);
        let bin = root.join("bin");
        fs::create_dir_all(&bin).expect("bin folder");
        for tool in [
            "sh", "git", "dirname", "mktemp", "sort", "cut", "grep", "printf", "cat", "rm",
            "touch", "tee", "uniq", "sed", "tr", "env", "head", "mkdir", "expr", "test", "python3",
        ] {
            if let Some(real) = which(tool) {
                std::os::unix::fs::symlink(real, bin.join(tool)).expect("symlink");
            }
        }
        let fake = "#!/bin/sh\nfor a in \"$@\"; do [ -f \"$a\" ] && grep -q FINDING \"$a\" && exit 1; done\nexit 0\n";
        let mut fakes = vec!["gfortran"];
        if with_javac {
            fakes.push("javac");
        }
        for tool in fakes {
            let file = bin.join(tool);
            fs::write(&file, fake).expect("fake linter");
            fs::set_permissions(&file, fs::Permissions::from_mode(0o755)).expect("mode");
        }
        let repo = root.join("repo");
        fs::create_dir_all(repo.join("tools")).expect("tools");
        fs::create_dir_all(repo.join("java/src")).expect("java");
        fs::create_dir_all(repo.join("fortran/src")).expect("fortran");
        fs::copy(script, repo.join("tools/lint.sh")).expect("copy script");
        fs::write(repo.join("java/src/A.java"), "class A {}\n").expect("A");
        fs::write(repo.join("fortran/src/a.f90"), "program a\nend program a\n").expect("a");
        let fixture = Fixture { root, bin };
        fixture.git(&["init", "-q"]);
        fixture.git(&["add", "-A"]);
        fixture.git(&[
            "-c",
            "user.name=t",
            "-c",
            "user.email=t@example.com",
            "commit",
            "-q",
            "-m",
            "start",
        ]);
        fixture.git(&["update-ref", "refs/remotes/origin/main", "HEAD"]);
        Some(fixture)
    }

    fn repo(&self) -> PathBuf {
        self.root.join("repo")
    }

    fn git(&self, args: &[&str]) {
        let status = Command::new(self.bin.join("git"))
            .args(args)
            .current_dir(self.repo())
            .env("PATH", &self.bin)
            .status()
            .expect("git");
        assert!(status.success(), "git {args:?}");
    }

    fn run(&self, args: &[&str]) -> (Output, String) {
        let out = Command::new(self.bin.join("sh"))
            .arg("tools/lint.sh")
            .args(args)
            .current_dir(self.repo())
            .env_clear()
            .env("PATH", &self.bin)
            .env("HOME", self.root.join("home"))
            .output()
            .expect("run lint.sh");
        let text = format!(
            "{}{}",
            String::from_utf8_lossy(&out.stdout),
            String::from_utf8_lossy(&out.stderr)
        );
        (out, text)
    }
}

impl Drop for Fixture {
    fn drop(&mut self) {
        let _ = fs::remove_dir_all(&self.root);
    }
}

#[test]
fn clean_branch_names_no_language() {
    let Some(fixture) = Fixture::new("clean", true) else {
        return;
    };
    let (out, text) = fixture.run(&[]);
    assert!(out.status.success(), "{text}");
    assert!(!text.contains("lint:"), "{text}");
}

#[test]
fn new_file_that_is_not_in_git_lints_only_its_language() {
    let Some(fixture) = Fixture::new("new_file", true) else {
        return;
    };
    fs::write(fixture.repo().join("java/src/B.java"), "class B {}\n").expect("B");
    let (out, text) = fixture.run(&[]);
    assert!(out.status.success(), "{text}");
    assert!(text.contains("lint: java is done"), "{text}");
    assert!(!text.contains("fortran"), "{text}");
}

#[test]
fn finding_exits_1_and_names_the_language() {
    let Some(fixture) = Fixture::new("finding", true) else {
        return;
    };
    fs::write(
        fixture.repo().join("java/src/B.java"),
        "class B { FINDING }\n",
    )
    .expect("B");
    fixture.git(&["add", "java/src/B.java"]);
    let (out, text) = fixture.run(&[]);
    assert_eq!(out.status.code(), Some(1), "{text}");
    assert!(text.contains("lint: java has findings"), "{text}");
    assert!(!text.contains("fortran"), "{text}");
}

#[test]
fn missing_tool_is_an_error() {
    let Some(fixture) = Fixture::new("missing", false) else {
        return;
    };
    let (out, text) = fixture.run(&["java"]);
    assert_eq!(out.status.code(), Some(1), "{text}");
    assert!(text.contains("MISSING TOOL: javac"), "{text}");
    assert!(text.contains("lint: java has findings"), "{text}");
}

#[test]
fn gate_keeps_the_excel_eslint_check() {
    let Some(script) = script() else {
        return;
    };
    let gate = fs::read_to_string(script.with_file_name("gate.sh")).expect("tools/gate.sh");
    assert!(
        gate.lines().any(|line| {
            line.trim()
                == "eslint --config excel/eslint.config.mjs --max-warnings 0 $ESLINT_TARGETS"
        }),
        "the gate must keep the Excel ESLint command and its options"
    );
}
