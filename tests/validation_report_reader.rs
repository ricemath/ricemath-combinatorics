//! The report reader propagates malformed input and preserves empty lists.

#[cfg(test)]
#[path = "../examples/validation_report/fixtures.rs"]
mod fixtures;

#[test]
fn report_reader_returns_errors_for_unknown_groups_and_invalid_numbers() {
    assert!(fixtures::rows("not_a_fixture_group").is_err());
    assert!(fixtures::list::<usize>("invalid").is_err());
    assert!(fixtures::list::<usize>("-1").is_err());
    let too_large = format!("{}0", u128::MAX);
    assert!(fixtures::list::<u128>(&too_large).is_err());
}

#[test]
fn report_reader_preserves_empty_lists_and_integer_bounds() -> Result<(), String> {
    assert_eq!(fixtures::list::<u8>("")?, Vec::<u8>::new());
    let text = format!("{},{}", u8::MIN, u8::MAX);
    assert_eq!(fixtures::list::<u8>(&text)?, vec![u8::MIN, u8::MAX]);
    Ok(())
}

#[test]
fn report_reader_keeps_fixture_arguments_and_values() -> Result<(), String> {
    let rows = fixtures::rows("permutation_rank")?;
    assert!(!rows.is_empty());
    for row in rows {
        assert_ne!(row.args, Vec::<&str>::new());
        let value: u128 = row.value.parse().map_err(|error| format!("{error}"))?;
        assert_eq!(value.to_string(), row.value);
    }
    Ok(())
}
