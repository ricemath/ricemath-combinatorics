//! The Linux shared library names itself with a SONAME, so a program keeps the short name, not the build path.
#![cfg(target_os = "linux")]

use std::path::{Path, PathBuf};
use std::process::Command;

const LIB: &str = "libricemath_combinatorics_capi.so";

#[cfg(test)]
fn workspace_root() -> PathBuf {
    Path::new(env!("CARGO_MANIFEST_DIR"))
        .join("..")
        .canonicalize()
        .expect("workspace root")
}

// Builds the release library when it is absent, then returns its path.
#[cfg(test)]
fn built_library() -> PathBuf {
    let root = workspace_root();
    let path = root.join("target/release").join(LIB);
    if !path.exists() {
        let status = Command::new(env!("CARGO"))
            .args([
                "build",
                "--offline",
                "--locked",
                "--release",
                "-p",
                "ricemath-combinatorics-capi",
            ])
            .current_dir(&root)
            .status()
            .expect("cargo build");
        assert!(status.success(), "cargo build failed");
    }
    assert!(path.exists(), "missing {}", path.display());
    path
}

#[cfg(test)]
fn readelf_dynamic(file: &Path) -> String {
    let out = Command::new("readelf")
        .arg("-d")
        .arg(file)
        .output()
        .expect("readelf");
    assert!(out.status.success(), "readelf failed on {}", file.display());
    String::from_utf8_lossy(&out.stdout).into_owned()
}

#[cfg(test)]
fn needed_entries(dynamic: &str) -> Vec<String> {
    dynamic
        .lines()
        .filter(|l| l.contains("(NEEDED)"))
        .filter_map(|l| {
            let start = l.find('[')? + 1;
            let end = l[start..].find(']')? + start;
            Some(l[start..end].to_string())
        })
        .collect()
}

#[test]
fn shared_library_has_soname_with_short_name() {
    let lib = built_library();
    let dynamic = readelf_dynamic(&lib);
    let soname = dynamic
        .lines()
        .find(|l| l.contains("(SONAME)"))
        .and_then(|l| {
            let start = l.find('[')? + 1;
            let end = l[start..].find(']')? + start;
            Some(l[start..end].to_string())
        });
    assert_eq!(soname.as_deref(), Some(LIB), "SONAME of {}", lib.display());
}

#[test]
fn program_linked_by_full_path_needs_only_short_name() {
    let lib = built_library();
    let dir = std::env::temp_dir().join(format!("capi-soname-{}", std::process::id()));
    std::fs::create_dir_all(&dir).expect("temp dir");
    let src = dir.join("main.c");
    let exe = dir.join("main");
    std::fs::write(&src, "int main(void) { return 0; }\n").expect("write source");
    let status = Command::new("cc")
        .arg(&src)
        // Keep the library in NEEDED even though the program uses none of its symbols.
        .arg("-Wl,--no-as-needed")
        .arg(&lib)
        .arg("-Wl,-rpath,/nonexistent")
        .arg("-o")
        .arg(&exe)
        .status()
        .expect("cc");
    assert!(status.success(), "cc failed");
    let needed = needed_entries(&readelf_dynamic(&exe));
    let _ = std::fs::remove_dir_all(&dir);
    assert!(
        needed.iter().any(|n| n == LIB),
        "NEEDED lacks {LIB}: {needed:?}"
    );
    assert!(
        needed.iter().all(|n| !n.contains('/')),
        "NEEDED has a path: {needed:?}"
    );
}
