//! The Python page starts with the `PyPI` install line and builds from source in a fresh clone.

const PAGE: &str = include_str!(concat!(env!("CARGO_MANIFEST_DIR"), "/python/README.md"));

const INSTALL_LINE: &str = "pip install pyrmathcombinatorics";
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

#[test]
fn page_has_pypi_install_line_and_no_unpublished_claim() {
    assert_eq!(page_faults(PAGE), Vec::<String>::new());
}

#[test]
fn page_fails_when_install_line_is_missing() {
    let without = PAGE.replace(INSTALL_LINE, "pip install ./python");
    let faults = page_faults(&without);
    assert!(
        faults.iter().any(|f| f.contains("missing install line")),
        "{faults:?}"
    );
}

#[test]
fn page_fails_when_it_says_not_published() {
    let text = format!("{PAGE}\nThis package is not published.\n");
    let faults = page_faults(&text);
    assert!(
        faults.iter().any(|f| f.contains("not published")),
        "{faults:?}"
    );
}
