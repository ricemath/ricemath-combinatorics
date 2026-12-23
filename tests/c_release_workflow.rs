//! The C archive workflow: pinned actions, current runners, names, and tag-only publishing.
use std::fs;

fn workflow() -> String {
    fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/.github/workflows/c-release.yml"
    ))
    .expect("workflow file")
}

#[test]
fn each_action_has_a_full_commit_id() {
    let text = workflow();
    let mut count = 0;
    for line in text.lines() {
        let Some(rest) = line.trim().strip_prefix("- uses: ") else {
            continue;
        };
        let spec = rest.split_whitespace().next().unwrap_or("");
        let (name, id) = spec.split_once('@').expect("action has a ref");
        assert!(!name.starts_with("ricemath/"), "{name}");
        assert!(
            id.len() == 40
                && id
                    .bytes()
                    .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b)),
            "{spec}"
        );
        count += 1;
    }
    assert!(count >= 4);
}

#[test]
fn no_retired_runner_is_used() {
    let text = workflow();
    for retired in [
        "macos-13",
        "macos-14",
        "macos-12",
        "ubuntu-20.04",
        "windows-2019",
    ] {
        assert!(!text.contains(retired), "{retired}");
    }
}

#[test]
fn names_match_cargo_toml() {
    let text = workflow();
    let root =
        fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/Cargo.toml")).expect("Cargo.toml");
    let capi = fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/capi/Cargo.toml"))
        .expect("capi Cargo.toml");
    assert!(root.contains("name = \"ricemath-combinatorics\""));
    assert!(capi.contains("name = \"ricemath-combinatorics-capi\""));
    assert!(capi.contains("name = \"ricemath_combinatorics_capi\""));
    assert!(text.contains("LIB_CAPI_PACKAGE: ricemath-combinatorics-capi"));
    assert!(text.contains("LIB_CAPI_FILE: ricemath_combinatorics_capi"));
    assert!(text.contains("LIB_HEADER: ricemath_combinatorics.h"));
    assert!(!text.contains("roots"));
}

#[test]
fn only_a_tag_publishes() {
    let text = workflow();
    assert!(text.contains("tags: ['v*', 'c-v*']"));
    assert!(text.contains("workflow_dispatch:"));
    let mut parts = text.split("\n  release:");
    let build = parts.next().unwrap_or("");
    let release = parts.next().expect("release job");
    assert!(release.contains("github.event_name == 'push'"));
    assert!(release.contains("refs/tags/v"));
    assert!(!build.contains("gh release"));
}
