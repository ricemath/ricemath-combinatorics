//! Fallible input for the fixture report.

use core::str::FromStr;

#[derive(Debug)]
pub(super) struct Row {
    pub(super) args: Vec<&'static str>,
    pub(super) value: &'static str,
}

pub(super) fn rows(function: &str) -> Result<Vec<Row>, String> {
    let mut found = Vec::new();
    for line in include_str!("../../tests/fixtures/values.tsv")
        .lines()
        .skip(2)
    {
        let mut columns = line.split('\t');
        if columns.next() != Some(function) {
            continue;
        }
        let missing = || format!("missing fixture column for {function}");
        let args = columns.next().ok_or_else(missing)?;
        let error = columns.next().ok_or_else(missing)?;
        let value = columns.next().ok_or_else(missing)?;
        let scale = columns.next().ok_or_else(missing)?;
        if (!error.is_empty() && !value.is_empty()) || scale.contains(';') {
            return Err(format!("invalid fixture row for {function}"));
        }
        found.push(Row {
            args: args.split(';').collect(),
            value,
        });
    }
    if found.is_empty() {
        return Err(format!("no fixture rows for {function}"));
    }
    Ok(found)
}

pub(super) fn list<T: FromStr>(text: &str) -> Result<Vec<T>, String> {
    text.split(',')
        .filter(|item| !item.is_empty())
        .map(|item| item.parse().map_err(|_| format!("not a number: {item}")))
        .collect()
}
