//! `platform-tests.yml` tests the unpacked crate package in each of its three jobs.
use std::fs;

#[cfg(test)]
fn text() -> String {
    fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../.github/workflows/platform-tests.yml"
    ))
    .expect("platform-tests.yml")
}

#[cfg(test)]
fn job(name: &str) -> String {
    let text = text();
    let start = text.find(&format!("\n  {name}:\n")).expect("job");
    let rest = &text[start + 1..];
    let end = rest[1..]
        .find("\n  ")
        .and_then(|_| {
            rest.match_indices("\n  ").map(|(i, _)| i).find(|&i| {
                let tail = &rest[i + 3..];
                !tail.starts_with(' ') && !tail.starts_with('\n')
            })
        })
        .unwrap_or(rest.len());
    rest[..end].to_string()
}

#[test]
fn each_job_tests_the_unpacked_package() {
    for name in ["native", "musl", "emulated"] {
        let body = job(name);
        assert!(
            body.contains("cargo package --no-verify"),
            "{name}: no package"
        );
        assert!(body.contains("tar -xzf"), "{name}: no unpack");
    }
    assert!(job("emulated").contains("cross test"));
}

#[test]
fn native_and_alpine_check_for_exactly_one_crate_file() {
    for name in ["native", "musl"] {
        assert!(
            job(name).contains("expected exactly one .crate file"),
            "{name}"
        );
    }
}

#[test]
fn windows_path_goes_through_cygpath() {
    assert!(job("native").contains("cygpath -u"));
}
