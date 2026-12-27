//! The Python page starts with the `PyPI` install line and builds from source in a fresh clone.

const INSTALL_LINE: &str = "pip install pyrmathcombinatorics";
/// A page that passes every check, used to test the checks themselves.
const SAMPLE: &str = "## Install\n\n```sh\npip install pyrmathcombinatorics\n```\n\n\
The release on PyPI can have fewer functions than this page.\n\n## Build from the source\n\n\
```sh\ncp LICENSE-MIT LICENSE-APACHE NOTICE python/\npython3 python/build_backend.py target/python-dist\n```\n";

const COPY_LINE: &str = "cp LICENSE-MIT LICENSE-APACHE NOTICE python/";
const BACKEND_LINE: &str = "python3 python/build_backend.py target/python-dist";

/// Return the faults of a page text. An empty list means the page passes.
fn page_faults(text: &str) -> Vec<String> {
    let mut faults = Vec::new();
    let Some(install) = text.find(INSTALL_LINE) else {
        faults.push(format!("missing install line: {INSTALL_LINE}"));
        return faults;
    };
    if let Some(build) = text.find("## Build from the source") {
        if install > build {
            faults.push("install line comes after the build from the source".to_string());
        }
    } else {
        faults.push("missing section: Build from the source".to_string());
    }
    if text.to_lowercase().contains("not published") {
        faults.push("page says the package is not published".to_string());
    }
    match (text.find(COPY_LINE), text.find(BACKEND_LINE)) {
        (Some(copy), Some(backend)) if copy < backend => {}
        (None, _) => faults.push(format!("missing copy step: {COPY_LINE}")),
        (Some(_), Some(_)) => faults.push("copy step comes after build_backend.py".to_string()),
        (_, None) => faults.push(format!("missing build step: {BACKEND_LINE}")),
    }
    faults
}

/// The page of the repository. The published crate has no python/ folder, so the page
/// check runs only in the repository, where the gate runs it.
fn repository_page() -> Option<String> {
    let path = concat!(env!("CARGO_MANIFEST_DIR"), "/python/README.md");
    std::fs::read_to_string(path).ok()
}

#[test]
fn page_has_pypi_install_line_and_no_unpublished_claim() {
    let Some(page) = repository_page() else {
        eprintln!("python/README.md is not in the published crate: page check skipped");
        return;
    };
    assert_eq!(page_faults(&page), Vec::<String>::new());
}

#[test]
fn page_fails_when_install_line_is_missing() {
    let without = SAMPLE.replace(INSTALL_LINE, "pip install ./python");
    let faults = page_faults(&without);
    assert!(
        faults.iter().any(|f| f.contains("missing install line")),
        "{faults:?}"
    );
}

#[test]
fn page_fails_when_it_says_not_published() {
    let text = format!("{SAMPLE}\nThis package is not published.\n");
    let faults = page_faults(&text);
    assert!(
        faults.iter().any(|f| f.contains("not published")),
        "{faults:?}"
    );
}
