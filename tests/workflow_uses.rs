//! Every `uses:` line of every workflow: no ricemath repository, and a full commit id for each action.
use std::fs;

fn workflows() -> Vec<(String, String)> {
    let dir = concat!(env!("CARGO_MANIFEST_DIR"), "/.github/workflows");
    let mut files = Vec::new();
    for entry in fs::read_dir(dir).expect("workflow folder") {
        let path = entry.expect("entry").path();
        let name = path
            .file_name()
            .expect("name")
            .to_string_lossy()
            .into_owned();
        if path
            .extension()
            .is_some_and(|ext| ext.eq_ignore_ascii_case("yml"))
        {
            files.push((name, fs::read_to_string(&path).expect("workflow file")));
        }
    }
    files
}

fn spec_of(line: &str) -> Option<&str> {
    let (_, rest) = line.split_once("uses:")?;
    if line.trim_start().starts_with('#') {
        return None;
    }
    rest.split_whitespace().next()
}

/// Returns a problem text for a `uses:` value, or `None` when it is allowed.
fn problem(spec: &str) -> Option<String> {
    if spec.starts_with("./") {
        return None;
    }
    if spec.starts_with("ricemath/") {
        return Some(format!("names a ricemath repository: {spec}"));
    }
    let id = spec.split_once('@').map_or("", |(_, id)| id);
    let full = id.len() == 40
        && id
            .bytes()
            .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b));
    if full {
        None
    } else {
        Some(format!("has no 40-character commit id: {spec}"))
    }
}

#[test]
fn no_uses_line_names_a_ricemath_repository_or_a_short_id() {
    let files = workflows();
    assert!(files.len() >= 10);
    for (name, text) in files {
        for line in text.lines() {
            if let Some(spec) = spec_of(line) {
                assert_eq!(problem(spec), None, "{name}");
            }
        }
    }
}

#[test]
fn the_check_fails_for_bad_uses_values() {
    assert!(
        problem("ricemath/x/.github/workflows/a.yml@0123456789012345678901234567890123456789")
            .is_some()
    );
    assert!(problem("actions/checkout@v4").is_some());
    assert!(problem("actions/checkout@3d3c42e5").is_some());
    assert!(problem("actions/checkout").is_some());
    assert!(problem("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1").is_none());
    assert!(problem("./.github/workflows/platform-tests.yml").is_none());
}

#[test]
fn wheels_keeps_the_publish_job_and_calls_its_own_file() {
    let files = workflows();
    let get = |n: &str| files.iter().find(|(f, _)| f == n).expect(n).1.clone();
    let wheels = get("wheels.yml");
    assert!(wheels.contains("tags: [\"py-v*\"]"));
    assert!(wheels.contains("  publish:\n"));
    assert!(wheels.contains("environment: pypi"));
    assert!(wheels.contains("id-token: write"));
    assert!(wheels.contains("uses: ./.github/workflows/platform-wheels.yml"));
    assert!(get("release-ci.yml").contains("uses: ./.github/workflows/platform-tests.yml"));
}
