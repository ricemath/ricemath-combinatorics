//! The files of the first release: workflows, Go licence files, and the owner's steps.
use std::fs;

fn read(path: &str) -> String {
    fs::read_to_string(format!("{}/{path}", env!("CARGO_MANIFEST_DIR"))).expect(path)
}

const WORKFLOWS: [&str; 3] = ["release.yml", "npm.yml", "cpan.yml"];

fn workflow(name: &str) -> String {
    read(&format!(".github/workflows/{name}"))
}

#[test]
fn each_workflow_has_the_yaml_top_keys() {
    for name in WORKFLOWS {
        let text = format!("\n{}", workflow(name));
        assert!(text.contains("\nname: "), "{name}");
        assert!(text.contains("\non:\n"), "{name}");
        assert!(text.contains("\njobs:\n"), "{name}");
        assert!(!text.contains('\t'), "{name}");
    }
}

#[test]
fn each_action_has_a_full_commit_id() {
    for name in WORKFLOWS {
        for line in workflow(name).lines() {
            let Some((_, rest)) = line.split_once("uses: ") else {
                continue;
            };
            let spec = rest.split_whitespace().next().unwrap_or("");
            let (_, id) = spec.split_once('@').expect("action has a ref");
            assert!(
                id.len() == 40 && id.bytes().all(|b| b.is_ascii_hexdigit()),
                "{name}: {spec}"
            );
        }
    }
}

#[test]
fn only_the_pause_account_is_a_stored_secret() {
    for name in WORKFLOWS {
        for line in workflow(name).lines() {
            let Some((_, rest)) = line.split_once("secrets.") else {
                continue;
            };
            assert!(
                name == "cpan.yml"
                    && (rest.starts_with("PAUSE_USER") || rest.starts_with("PAUSE_PASSWORD")),
                "{name}: {line}"
            );
        }
    }
}

#[test]
fn each_workflow_publishes_for_its_own_tag_only() {
    let release = workflow("release.yml");
    assert!(release.contains("tags: [\"v*\"]"));
    assert!(release.contains("if: startsWith(github.ref, 'refs/tags/v')"));
    assert!(release.contains("id-token: write"));
    let npm = workflow("npm.yml");
    assert!(npm.contains("tags: ['npm-v*']"));
    assert!(npm.contains("startsWith(github.ref_name, 'npm-v')"));
    assert!(npm.contains("workflow_dispatch:"));
    let cpan = workflow("cpan.yml");
    assert!(cpan.contains("tags: [\"perl-v*\"]"));
    assert!(cpan.contains("startsWith(github.ref, 'refs/tags/perl-v')"));
    assert!(!cpan.contains("\"v*\""));
}

#[test]
fn the_workflows_use_scripts_that_exist() {
    assert!(read("wasm/build-npm.sh").contains("ricemath-combinatorics-wasm"));
    assert!(read("wasm/tests/package.mjs").contains("npm"));
    assert!(read("perl/Makefile.PL").contains("Math::RiceMath::Combinatorics"));
    assert!(workflow("cpan.yml").contains("Math-RiceMath-Combinatorics-"));
    assert!(workflow("npm.yml").contains("wasm/tests/package.mjs"));
}

#[test]
fn the_package_is_public_at_version_0_1_0() {
    let cargo = read("Cargo.toml");
    assert!(!cargo.contains("publish = false"));
    assert!(cargo.contains("\nversion = \"0.1.0\"\n"));
    let wheels = workflow("wheels.yml");
    assert!(wheels.contains("tags: [\"py-v*\"]"));
    assert!(wheels.contains("environment: pypi"));
    assert!(wheels.contains("id-token: write"));
    assert!(wheels.contains("if: startsWith(github.ref, 'refs/tags/py-v')"));
}

#[test]
fn go_has_the_licence_files_and_the_module_path() {
    for name in ["LICENSE-MIT", "LICENSE-APACHE", "NOTICE"] {
        assert_eq!(read(name), read(&format!("go/{name}")), "{name}");
    }
    assert!(read("go/go.mod").starts_with("module ricemath.com/combinatorics\n"));
}

#[test]
fn the_owner_document_names_each_registry_tag_and_check() {
    let doc = read("docs/release-first.md");
    for needle in [
        "## crates.io",
        "## npm",
        "## CPAN",
        "## Go",
        "`v<version>`",
        "`npm-v<version>`",
        "`perl-v<version>`",
        "`go/v<version>`",
        "Check:",
    ] {
        assert!(doc.contains(needle), "{needle}");
    }
    assert_eq!(doc.matches("\nCheck:").count(), 4);
}
