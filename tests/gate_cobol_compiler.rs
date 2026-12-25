//! The gate compiles COBOL with the `cobc` whose version it checked: no line of tools/gate.sh puts /usr/bin in front of PATH.
use std::fs;

fn gate_text() -> String {
    fs::read_to_string(concat!(env!("CARGO_MANIFEST_DIR"), "/tools/gate.sh")).expect("gate script")
}

#[test]
fn no_gate_line_puts_usr_bin_in_front_of_path_for_a_compiler() {
    let offending: Vec<String> = gate_text()
        .lines()
        .filter(|line| line.contains("/usr/bin") && line.contains("PATH="))
        .map(str::to_owned)
        .collect();
    assert!(
        offending.is_empty(),
        "PATH=/usr/bin override found: {offending:?}"
    );
}

#[test]
fn cobol_build_lines_run_with_the_checked_compiler() {
    let text = gate_text();
    let builds: Vec<&str> = text
        .lines()
        .filter(|line| line.contains("cobol/tools/build.sh"))
        .collect();
    assert_eq!(builds.len(), 2, "two COBOL build lines");
    for line in builds {
        let call = line.trim_start().trim_start_matches("if ! ");
        assert!(call.starts_with("bash cobol/tools/build.sh"), "{line}");
    }
}

#[test]
fn version_check_refuses_gnucobol_3_1() {
    let text = gate_text();
    assert!(
        text.contains("GnuCOBOL\\)\\s+(\\d+)\\.(\\d+)"),
        "version check reads major and minor"
    );
    assert!(
        text.contains("(int(m.group(1)), int(m.group(2))) >= (3, 2)"),
        "version check requires 3.2"
    );
    assert!(
        text.contains("cobc must be GnuCOBOL 3.2 or later"),
        "error text names 3.2"
    );
}

#[test]
fn cob_cc_defaults_to_system_gcc_only_for_cobol_steps() {
    let text = gate_text();
    assert!(
        text.contains("if [ -z \"${COB_CC:-}\" ] && [ -x /usr/bin/gcc ]; then export COB_CC=/usr/bin/gcc; cobol_cc_set=1; fi"),
        "COB_CC default is set only when empty and /usr/bin/gcc exists"
    );
    assert!(
        text.contains("if [ \"$cobol_cc_set\" = 1 ]; then unset COB_CC; fi"),
        "COB_CC default is removed after the COBOL steps"
    );
}
