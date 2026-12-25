//! Each function with a section in `docs/pages/functions.md` is in `docs/validation-report.json`
//! or in `NOT_IN_REPORT` with a reason. A name in both places is an error.

/// Functions with no reference rows: name and reason. A function with an error outside its
/// tolerance goes here with the words "open fault" and the numbers.
const NOT_IN_REPORT: [(&str, &str); 0] = [];

fn documented() -> Vec<String> {
    let text = std::fs::read_to_string("docs/pages/functions.md").unwrap_or_default();
    text.lines()
        .filter_map(|l| l.strip_prefix("### "))
        .map(|l| l.trim().to_owned())
        .collect()
}

fn reported() -> Vec<String> {
    let text = std::fs::read_to_string("docs/validation-report.json").unwrap_or_default();
    text.split("\"name\":\"")
        .skip(1)
        .filter_map(|p| p.split('"').next())
        .map(str::to_owned)
        .collect()
}

#[test]
fn each_documented_function_is_in_the_report_or_listed_with_a_reason() {
    let (docs, report) = (documented(), reported());
    assert!(docs.len() >= 24, "functions page not read");
    for name in &docs {
        let listed = NOT_IN_REPORT.iter().find(|(n, _)| n == name);
        let in_report = report.contains(name);
        assert!(
            in_report || listed.is_some_and(|(_, why)| !why.is_empty()),
            "{name} is neither in the report nor in NOT_IN_REPORT with a reason"
        );
        assert!(
            !(in_report && listed.is_some()),
            "{name} is in the report and in NOT_IN_REPORT"
        );
    }
}
