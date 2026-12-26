//! `tools/check_pages.py` fails for a user page without the footer.
use std::fs;
use std::process::Command;

fn run(root: &std::path::Path) -> (bool, String) {
    let tools = root.join("tools");
    if root != std::path::Path::new(env!("CARGO_MANIFEST_DIR")) {
        let script = format!("{}/tools/check_pages.py", env!("CARGO_MANIFEST_DIR"));
        fs::create_dir_all(&tools).expect("tools folder");
        fs::copy(&script, tools.join("check_pages.py")).expect("copy");
    }
    let out = Command::new("python3")
        .arg("-I")
        .arg(tools.join("check_pages.py"))
        .output()
        .expect("python3");
    let text =
        String::from_utf8_lossy(&out.stderr).into_owned() + &String::from_utf8_lossy(&out.stdout);
    (out.status.success(), text)
}

#[test]
fn the_check_names_a_page_without_the_footer() {
    let root = std::env::temp_dir().join(format!("check_pages_{}", std::process::id()));
    fs::create_dir_all(root.join("docs/pages")).expect("folders");
    for name in [
        "README.md",
        "docs/pages/functions.md",
        "docs/pages/under-construction.md",
    ] {
        fs::write(root.join(name), "# Page\n").expect("page");
    }
    let (ok, text) = run(&root);
    assert!(!ok);
    assert!(
        text.contains("README.md: missing: justanyone.com"),
        "{text}"
    );
    fs::remove_dir_all(&root).expect("clean");
}

#[test]
fn the_check_passes_for_this_repository() {
    let (ok, text) = run(std::path::Path::new(env!("CARGO_MANIFEST_DIR")));
    assert!(ok, "{text}");
    assert!(text.contains("user pages: ok"), "{text}");
}
