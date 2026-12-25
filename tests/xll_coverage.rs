//! Coverage of the Excel XLL folder: every C export of `capi/include/ricemath_combinatorics.h`
//! has a UDF row (`RM_UDF(...)`) in `excel-xll/src/udf_list.h`. No exceptions: every function
//! has a row. The test reads both files in place and names each missing function.

use std::fs;
use std::path::Path;

const PREFIX: &str = "rm_combinatorics_";

/// The C export names declared in the header: lines `<type> rm_combinatorics_<name>(`.
fn header_exports(header: &str) -> Vec<String> {
    let mut names = Vec::new();
    for line in header.lines() {
        if let Some(pos) = line.find(PREFIX) {
            let before = &line[..pos];
            let is_decl = before == "int32_t " || before == "void ";
            if is_decl {
                let rest = &line[pos + PREFIX.len()..];
                if let Some(end) = rest.find('(') {
                    names.push(rest[..end].to_string());
                }
            }
        }
    }
    names
}

/// The C names of the UDF rows: `RM_UDF(<c_name>, ...` at the start of a line.
fn udf_names(list: &str) -> Vec<String> {
    let mut names = Vec::new();
    for line in list.lines() {
        if let Some(rest) = line.strip_prefix("RM_UDF(") {
            if let Some(end) = rest.find(',') {
                names.push(rest[..end].trim().to_string());
            }
        }
    }
    names
}

/// The exports that have no UDF row, in header order.
fn missing_udfs(header: &str, list: &str) -> Vec<String> {
    let rows = udf_names(list);
    header_exports(header)
        .into_iter()
        .filter(|name| !rows.iter().any(|row| row == name))
        .collect()
}

fn read(rel: &str) -> String {
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join(rel);
    match fs::read_to_string(&path) {
        Ok(text) => text,
        Err(err) => panic!("cannot read {}: {err}", path.display()),
    }
}

#[test]
fn every_c_export_has_an_xll_udf_row() {
    let header = read("capi/include/ricemath_combinatorics.h");
    let list = read("excel-xll/src/udf_list.h");
    assert!(
        !header_exports(&header).is_empty(),
        "no exports found in the header"
    );
    let missing = missing_udfs(&header, &list);
    assert!(
        missing.is_empty(),
        "XLL folder has no UDF row for: {missing:?}"
    );
}

#[test]
fn a_copy_without_a_function_names_it() {
    let header = read("capi/include/ricemath_combinatorics.h");
    let list = read("excel-xll/src/udf_list.h");
    let mut without = String::new();
    for line in list.lines() {
        if !line.starts_with("RM_UDF(permutation_unrank,") {
            without.push_str(line);
            without.push('\n');
        }
    }
    let missing = missing_udfs(&header, &without);
    assert_eq!(missing, vec!["permutation_unrank".to_string()]);
}
