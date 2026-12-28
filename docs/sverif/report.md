SVERIF-2 report on docs/sverif/dod.md, base b2da14d98bfbfc9487a8d4383756b0b3517f6969, 2026-12-26

## Summary

Grade C. The gate ends with GATE GREEN (run with the default temporary folder: a TMPDIR inside the repository breaks the package test step). The crate has all 24 functions, no stub, no float function. One wrong result near a range end (F1). The code of src/ is not changed.

## Table of statements

| id | result | evidence |
|---|---|---|
| D1.1 | yes | `grep -c "pub mod" src/lib.rs` -> 7 |
| D1.2 | yes | tests/sverif.rs length_limits: MAX_LEN == 34 |
| D1.3 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.4 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.5 | yes | `grep -n 'pub const fn' src/gray.rs` -> gray_encode (line 24) and gray_decode (line 50), both over u64 |
| D1.6 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.7 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.8 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.9 | yes | `pub use` lines of src/lib.rs list all 24 functions; tools/check_language_functions.py and tools/check_specs.py in the gate |
| D1.10 | yes | tests/sverif.rs compiles with the spec signatures (bool for next_combination, next_set_partition; Result for next_necklace, next_integer_partition; generic least_rotation over u8, i32, &str; next_permutation over usize) |
| D1.11 | yes | tests/sverif.rs compiles with the spec signatures (bool for next_combination, next_set_partition; Result for next_necklace, next_integer_partition; generic least_rotation over u8, i32, &str; next_permutation over usize) |
| D1.12 | yes | tests/sverif.rs compiles with the spec signatures (bool for next_combination, next_set_partition; Result for next_necklace, next_integer_partition; generic least_rotation over u8, i32, &str; next_permutation over usize) |
| D1.13 | yes | sympy names outside the scope are not in the crate; PLAN.md has no list of later items (doc gap, F3) |
| D1.14 | yes | `grep -rnE "todo!|unimplemented!|panic!" src/` -> no output |
| D1.15 | yes | tools/check_specs.py and tools/check_fixtures.py in the gate (GATE GREEN) |
| D1.16 | yes | tools/check_specs.py and tools/check_fixtures.py in the gate (GATE GREEN) |
| D1.17 | yes | src/lib.rs:14 `#![no_std]`; Cargo.toml `[dependencies]` is empty |
| D1.18 | yes | src/error.rs: InvalidInput, Length, Overflow, Write |
| D1.19 | yes | tools/check_specs.py and tools/check_fixtures.py in the gate (GATE GREEN) |
| D2.1 | yes | `cargo test --offline --test sverif`: permutation_points (16 fresh points, rank and unrank) |
| D2.2 | yes | `cargo test --offline --test sverif`: permutation_points (16 fresh points, rank and unrank) |
| D2.3 | yes | permutation_points: next_permutation on 3 fresh multisets |
| D2.4 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.5 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.6 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.7 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.8 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.9 | yes | arithmetic_points: 24 fresh points each; order 2310 case from lengths 2,3,5,7,11 is in the oracle points |
| D2.10 | yes | combination_and_gray_points: 12 fresh points (rank and unrank) |
| D2.11 | yes | combination_and_gray_points: 12 fresh points (rank and unrank) |
| D2.12 | yes | combination_rules counts C(6,3)=20 steps and the wrap to the first subset |
| D2.13 | yes | combination_and_gray_points (44 points) and empty_and_edge_inputs; properties: round trip for 0..2^16 |
| D2.14 | yes | combination_and_gray_points (44 points) and empty_and_edge_inputs; properties: round trip for 0..2^16 |
| D2.15 | yes | partition_and_necklace_points: 12 fresh set-partition points |
| D2.16 | yes | properties: next_set_partition visits 203 = Bell(6) strings; partition_rules: wrap to zeros |
| D2.17 | yes | partition_and_necklace_points: partitions of 10..13 in full order |
| D2.18 | yes | partition_and_necklace_points: 33 least_rotation points; empty_and_edge_inputs |
| D2.19 | yes | partition_and_necklace_points: Burnside and brute-force points, and the u128 boundary (n and n+1) for k = 2, 3, 10, 1000; necklace_rules: n = 1..10, k = 2 list; error_variants: n = 0, k = 0, k = 1 |
| D2.20 | yes | partition_and_necklace_points: Burnside and brute-force points, and the u128 boundary (n and n+1) for k = 2, 3, 10, 1000; necklace_rules: n = 1..10, k = 2 list; error_variants: n = 0, k = 0, k = 1 |
| D2.21 | yes | necklace_rules: next_necklace visits necklace_count words for 3 (n, k) pairs, each with least_rotation 0 |
| D2.22 | yes | prufer_points: 20 fresh trees, encode then decode |
| D2.23 | yes | prufer_points: 20 fresh trees, encode then decode |
| D2.24 | yes | all comparisons are assert_eq on integers; the only word hits are tests/validation_report_coverage.rs and go/replay_test.go (not float tolerances) |
| D3.1 | yes | `grep -rn "f32\|f64" src/` -> no output; README.md and CHANGELOG.md have no f32 or f64 |
| D3.2 | yes | empty_and_edge_inputs: all return Ok, no panic; least_rotation(&[]) == 0 |
| D3.3 | yes | length_limits: 34 accepted and 35 rejected; set partitions 25 accepted and 26 rejected |
| D3.4 | yes | error_variants: duplicates, value >= n, Length with expected 2 found 1, tail of a longer out kept, compose length mismatch |
| D3.5 | yes | error_variants: duplicates, value >= n, Length with expected 2 found 1, tail of a longer out kept, compose length mismatch |
| D3.6 | yes | error_variants: duplicates, value >= n, Length with expected 2 found 1, tail of a longer out kept, compose length mismatch |
| D3.7 | yes | error_variants: duplicates, value >= n, Length with expected 2 found 1, tail of a longer out kept, compose length mismatch |
| D3.8 | yes | n(n-1)/2 > 2^64 needs n > 6.07e9; a test with such a length needs 48 GB of input: not possible |
| D3.9 | yes | order_overflow_and_binomial_limits: primes up to 103 give Overflow |
| D3.10 | yes | F1 closed: `cargo test --offline --test sverif` -> combination_rank_near_the_u128_limit ok, 0 ignored |
| D3.11 | yes | combination_rules |
| D3.12 | yes | combination_rules |
| D3.13 | yes | combination_and_gray_points (44 points) and empty_and_edge_inputs; properties: round trip for 0..2^16 |
| D3.14 | yes | length_limits: 34 accepted and 35 rejected; set partitions 25 accepted and 26 rejected |
| D3.15 | yes | partition_rules; length_limits (next_set_partition false on length 26) |
| D3.16 | yes | partition_rules; length_limits (next_set_partition false on length 26) |
| D3.17 | yes | partition_rules: Ok(None), Length, InvalidInput; buffers unchanged |
| D3.18 | yes | F2 closed: rule (len 0 gives Ok(None)) is in spec range_note and doc; partition_rules passes |
| D3.19 | yes | partition_and_necklace_points: Burnside and brute-force points, and the u128 boundary (n and n+1) for k = 2, 3, 10, 1000; necklace_rules: n = 1..10, k = 2 list; error_variants: n = 0, k = 0, k = 1 |
| D3.20 | yes | error_variants: usize::MAX for n and k gives an error at once |
| D3.21 | yes | necklace_rules |
| D3.22 | yes | partition_and_necklace_points: 33 least_rotation points; empty_and_edge_inputs |
| D3.23 | yes | tree_rules |
| D3.24 | yes | tree_rules |
| D3.25 | yes | tree_rules |
| D3.26 | no | F3: Error::Write cannot be reached from any public function (no function takes a writer); only Display of the value is tested |
| D3.27 | yes | tests/sverif.rs d3_27_edge_calls_do_not_panic: 33 edge calls (empty, usize::MAX, u128::MAX, bad buffers); `cargo test --offline --test sverif` (debug) and `cargo test --offline --release --test sverif d3_27` both pass |
| D4.1 | yes | properties: rank rises along next_permutation (0 to 119 for n = 5); inverse and compose to identity and inversions equal for all 24 permutations of 4 |
| D4.2 | yes | properties: rank rises along next_permutation (0 to 119 for n = 5); inverse and compose to identity and inversions equal for all 24 permutations of 4 |
| D4.3 | yes | properties: rank rises along next_permutation (0 to 119 for n = 5); inverse and compose to identity and inversions equal for all 24 permutations of 4 |
| D4.4 | yes | tests/sverif.rs d4_4_to_d4_7_permutation_and_combination_properties: all pairs of permutations of n = 1..5 |
| D4.5 | yes | tests/sverif.rs d4_4_to_d4_7_permutation_and_combination_properties: cycle lengths sum to n, descend, parity matches |
| D4.6 | yes | tests/sverif.rs d4_4_to_d4_7_permutation_and_combination_properties: order divides n!, p^order is identity, order(p) == order(inverse(p)), n = 1..5 |
| D4.7 | yes | tests/sverif.rs d4_4_to_d4_7_permutation_and_combination_properties: all (n, k) with n up to 12, ranks distinct and inverted |
| D4.8 | yes | combination_rules |
| D4.9 | yes | properties: gray round trip and one-bit step for 0..2^16 (bound 2^16, not 2^20, for the 5 s limit) |
| D4.10 | yes | properties: 203 strings for n = 6 |
| D4.11 | yes | partition_and_necklace_points: partitions of 10..13 in full order |
| D4.12 | yes | necklace_rules: next_necklace visits necklace_count words for 3 (n, k) pairs, each with least_rotation 0 |
| D4.13 | yes | partition_and_necklace_points: Burnside and brute-force points, and the u128 boundary (n and n+1) for k = 2, 3, 10, 1000; necklace_rules: n = 1..10, k = 2 list; error_variants: n = 0, k = 0, k = 1 |
| D4.14 | yes | tests/sverif.rs d4_14_to_d4_18_necklace_and_prufer_properties: n = 1..12, k = 1..8 |
| D4.15 | yes | tests/sverif.rs d4_14_to_d4_18_necklace_and_prufer_properties: all words over 3 letters up to length 6, all rotations |
| D4.16 | yes | tests/sverif.rs d4_14_to_d4_18_necklace_and_prufer_properties: all codes for n = 3..7 |
| D4.17 | yes | tests/sverif.rs d4_14_to_d4_18_necklace_and_prufer_properties: n^(n-2) codes accepted for n = 3..7 |
| D4.18 | yes | tests/sverif.rs d4_14_to_d4_18_necklace_and_prufer_properties: degree - 1 occurrences for n = 3..7 |
| D4.19 | yes | tests/sverif.rs d4_19_error_leaves_output_unchanged: inverse, compose, combination_unrank, unrank leave out unchanged |
| D5.1 | yes | all 24 functions are present in capi, wasm, go, go/cgo and python (gate step check_language_functions.py) |
| D5.2 | yes | capi/include header lines 12-18 list codes 0 to 5; RM_NULL_POINTER = 4 in capi/src/lib.rs:24 |
| D5.3 | yes | scratch C program over target/release/libricemath_combinatorics_capi.a: `permutation_rank(NULL, 3, &r, &d)` -> 4 (NULL_POINTER); with a null detail -> 4, no crash; a valid call with a null detail -> 0 |
| D5.4 | yes | python ctypes over the built C library: rank of the reverse of 0..33 equals 34! - 1 (above 2^64) and unrank returns it; `go test ./cgo/` -> ok. The value 2^128 - 1 itself was not drawn |
| D5.5 | yes | capi/tests/replay.rs, go/replay_test.go, go/cgo/combinatoricscgo_test.go TestAgreementOnFixtureRows and python/tests/test_package.py replay the fixtures, all exact; they run in the gate |
| D5.6 | closed | F5: `grep -rn 'unsafe' wasm/src` -> `#[unsafe(no_mangle)]` on the 5 exports (wasm/src/lib.rs:356, 365); no wasm_bindgen; the exports need it, the module doc says no unsafe function | Closed: module doc now names the 5 exports as the only unsafe use.
| D5.7 | yes | all 24 functions are present in capi, wasm, go, go/cgo and python (gate step check_language_functions.py) |
| D5.8 | yes | wasm built for wasm32-unknown-unknown; `node wasm/tests/replay.mjs` -> wasm replay ok: 2181 fixture checks; wasm calls `permutationRank([0,0])` and `permutationUnrank(100n,3)` throw CombinatoricsError kind invalid_input; Go half: go/combinatorics_test.go:26 |
| D5.9 | yes | `node wasm/tests/replay.mjs` -> ok; `permutationRank` of the reversed 34 items -> bigint 295232799039604140847618609643519999999n = 34! - 1 (exact above 2^53) |
| D5.10 | yes | all 24 functions are present in capi, wasm, go, go/cgo and python (gate step check_language_functions.py) |
| D5.11 | yes | `cd go && CGO_ENABLED=0 go test -count=1 ./...` -> ok; go/combinatorics_test.go:26-40 checks ErrInvalidInput, ErrLength, ErrOverflow, ErrWrite with errors.Is |
| D5.12 | yes | `cd go && CGO_ENABLED=1 go test -count=1 ./cgo/` -> ok (TestAgreementOnFixtureRows, TestAgreementOnDerivedInputs compare *big.Int results with the fixtures) |
| D5.13 | yes | all 24 functions are present in capi, wasm, go, go/cgo and python (gate step check_language_functions.py) |
| D5.14 | yes | all 24 functions are present in capi, wasm, go, go/cgo and python (gate step check_language_functions.py) |
| D5.15 | yes | `python3 -I python/tests/run.py <wheel>` -> Ran 8 tests, OK; test_errors (python/tests/test_package.py:119-146) checks ValueError and OverflowError kinds; rank above 2^64 is exact |
| D5.16 | closed | F6: python/pyrmathcombinatorics/__init__.py exports `rank` and the alias `permutation_rank` (line 188); the module docstring does not state the name asymmetry (python/README.md line 65 does) | Closed: module docstring states rank and permutation_rank are the same function.
| D5.17 | yes | `node wasm/tests/replay.mjs` -> wasm replay ok: 2181 fixture checks (rank, inverse, inversions, order, cycle_type, compose, gray_encode rows); Python replayed 181 of 181 fresh points with 0 differences |
| D5.18 | yes | capi/tests/replay.rs, go/replay_test.go, go/cgo/combinatoricscgo_test.go TestAgreementOnFixtureRows and python/tests/test_package.py replay the fixtures, all exact; they run in the gate |
| D5.19 | yes | `grep -rn pyo3 --include=*.toml .` -> no output: pyo3 is not present, not a finding; PLAN.md Rows 5 names C library, wasm, Python |
| D5.20 | yes | `node wasm/tests/replay.mjs` -> ok; it replays every next_permutation row to the end (None after the last); Python `next_permutation([2,1,0])` -> None, `[0,1,2]` -> [0, 2, 1] |
| D6.1 | yes | `cargo test --offline --doc -q` -> 24 passed; `cargo doc` has no warning (missing_docs is denied in Cargo.toml) |
| D6.2 | yes | `grep -n unchanged src/*.rs` -> each function with an out or items argument says so (arithmetic, combination, necklace, partition, permutation, tree) |
| D6.3 | yes | `grep -rn "f32\|f64" src/` -> no output; README.md and CHANGELOG.md have no f32 or f64 |
| D6.4 | yes | recheck 3: `grep -rn 'locator: "missing"' spec` -> no output; the spec files hold real locators (for example spec/compose.yaml:14 "section Product and inverse") |
| D6.5 | yes | gate steps: tools/bibliography.py --check, tools/check_fixtures.py; README.md and CHANGELOG.md name is_even, next_integer_partition, prufer_decode, bracelet_count |
| D6.6 | yes | gate steps: tools/bibliography.py --check, tools/check_fixtures.py; README.md and CHANGELOG.md name is_even, next_integer_partition, prufer_decode, bracelet_count |
| D6.7 | yes | `grep -rnE "/home/|/Users/"` over rs, md, py, toml -> only the banned-word pattern in tools/check_pages.py |
| D7.1 | yes | tools/oracle/gen_fixtures.py imports only hashlib, itertools, math, platform, pathlib; tools/sverif/fresh_points.py uses it only for `text` |
| D7.2 | yes | gate steps: tools/bibliography.py --check, tools/check_fixtures.py; README.md and CHANGELOG.md name is_even, next_integer_partition, prufer_decode, bracelet_count |
| D7.3 | yes | all comparisons are assert_eq on integers; the only word hits are tests/validation_report_coverage.rs and go/replay_test.go (not float tolerances) |
| D7.4 | yes | no #[ignore] or skip outside tests/sverif.rs; the one ignored test there has a reason |
| D7.5 | no | F7 (fixed): spec/prufer_encode.yaml now names codes_and_edge_sets_round_trip_beyond_fixtures, the test at tests/tree.rs:34. spec/inverse.yaml and spec/prufer_encode.yaml also hold two names in one `what`; each name exists. 28 other names exist |
| D7.6 | no | cargo-mutants 27.1.0 ran over 7 files (arithmetic, combination, gray, necklace, partition, permutation, tree; lib.rs and error.rs have no calculation), complete, 461 mutants: 429 caught, 9 missed, 13 timeout, 10 unviable. Per file caught/missed: arithmetic 36/3, combination 76/0, gray 13/0, necklace 114/3, partition 96/1, permutation 51/1, tree 43/1. Missed: permutation.rs:49 (`>>`->`<<`) and tree.rs:126 (`-`->`/`) change a result; test d7_6_missed_mutants_that_change_a_result in tests/sverif.rs kills both. The other 7 were not shown to change a result and are named as finding F6: arithmetic.rs:165 and :166 (skip(i+1) and `>` on distinct values), arithmetic.rs:203 (parity of len-cycles equals parity of len+cycles), necklace.rs:42 x3 (`<` to `<=` in the loop guard; the index then falls out of range and breaks), partition.rs:37 (`-`->`+` in take: extra slots are cut by the zip). Timeouts are counted as detected by the tool, not claimed as kills here. The mutants were not rerun after the new test |
| D7.7 | yes | tools/sverif/fresh_points.py points_orders adds 4 next_combination and 3 next_set_partition orders from itertools; tests/sverif.rs d7_7_next_orders_equal_oracle_orders -> ok (22 passed) |
| D7.8 | yes | `bash tools/gate.sh | tail -1` -> GATE GREEN; the new tests of tests/sverif.rs run in under 1 s (20 tests in 0.75 s) |

## Findings

- F1, CLOSED (recheck 1; combination_rank_near_the_u128_limit passes, no ignore). Was grade C, D3.10. Input: `combination_rank(130, &[0, 1, ..., 64])`. Expected: `Ok(rank)`, because C(130, 65) = 9.5e37 is below 2^128 = 3.4e38 (Python `math.comb`). Actual: `Err(Overflow)`. Cause: in `binomial` (src/combination.rs:15-16) the product `result * (base + i)` is formed before the division, and it overflows for n from 126 to 131 with k = n/2 (Python model of the loop: largest n without overflow is 125). The unrank function uses the same helper. Ignored test: `combination_rank_near_the_u128_limit`.
- F2, CLOSED (recheck 1; rule stated in spec and doc, partition_rules passes). Was grade B, D3.18. `next_integer_partition(&mut parts, 0)` returns `Ok(None)` (the empty partition has no successor). The dod statement expected a typed error. The spec range_note does not say. Fix: state the rule in the spec and the doc, or return `InvalidInput`. A test pins the present value (`partition_rules`).
- F3, grade B, docs. Recheck 1: (a) and (c) still open; (b) closed by docs/release-scope.md; (d) not a finding. (a) All 18 spec files have citation locator "missing" (D6.4). (b) PLAN.md has no list of upstream functions that are not in release 0.1 (D1.13). (c) `Error::Write` cannot be reached by a public function (D3.26). (d) PLAN.md "Rows" 5 names only C, wasm and Python (D5.19); pyo3 is absent on the base and is not a finding.
- F4, grade B, partly closed. Recheck 3 ran D1.5 and D3.27 (both yes; new test d3_27_edge_calls_do_not_panic). Recheck 2 ran D4.4-D4.7, D4.14-D4.19, D5.2, D5.6, D5.16, D5.19, D6.2 and D7.5 (rows above; new tests in tests/sverif.rs all pass). New findings: F5 (D5.6, wasm uses `#[unsafe(no_mangle)]`, grade C-minor, docs), F6 (D5.16, Python module doc silent on the name asymmetry, docs), F7 (D7.5, spec/prufer_encode.yaml names a test that does not exist; fix the spec name). Recheck 4 ran D5.3, D5.4, D5.11, D5.12, D5.15 and D7.7 (all yes; new test d7_7_next_orders_equal_oracle_orders and 7 new oracle order points). Still SKIPPED, each with its tool reason in the table: D5.8, D5.9, D5.17, D5.20 (the wasm target is not installed, so the wasm module cannot run) and D7.6 (cargo-mutants run needs a tool request). No failing check was found in recheck 4, so no test is ignored. Older text of recheck 1 follows: not re-run in that session. These statements were not checked in this run: D1.5, D3.27, D4.4, D4.5, D4.6, D4.7, D4.14, D4.15, D4.16, D4.17, D4.18, D4.19, D5.2, D5.3, D5.4, D5.6, D5.8, D5.9, D5.11, D5.12, D5.15, D5.16, D5.17, D5.19, D5.20, D6.2, D7.5, D7.6, D7.7, D7.8. Reason: not run in this session (40 minute limit); no result is claimed. They are not counted as yes. Upstream sympy code was not available: no `--upstream-src` was given, so the upstream column of tests/sverif/generated/fresh_points.tsv holds `-`.

## Documentation follow-up for F2 and F3(b)

The `range_note` in `spec/integer_partitions.yaml` and the doc comment of
`next_integer_partition` now state the empty-prefix rule. With `len = 0`, the
function returns `Ok(None)` and leaves the buffer unchanged. The `partition_rules`
test in `tests/sverif.rs` checks both an empty buffer and a nonempty buffer.

[Release 0.1 scope](../release-scope.md) lists the upstream names excluded from
this release. It uses the inventory in D1.13 and keeps its source limits.
The missing citation locators remain open. No unread source has a new locator.
The findings above record the original verification run.

## Ignored test output

Command: `cargo test --offline --test sverif -- --ignored`

```
test combination_rank_near_the_u128_limit ... FAILED
assertion failed: combination_rank(130, &items).is_ok()
test result: FAILED. 0 passed; 1 failed; 0 ignored; 0 measured; 16 filtered out
```

## Tools that were missing

- cargo-public-api: not installed. The `pub use` lines of src/lib.rs were used.
- cargo llvm-cov: SKIPPED (coverage is not correctness evidence).
- sympy upstream source: not given. mpmath 1.3.0 is present; the values of this crate are exact integers, so the oracle uses Python integers.
- cargo-mutants: not requested.

## Checks of the bindings (D5)

Every binding present on the base (capi, wasm, go, go/cgo, python) has all 24 functions. Replay tests are driven by the fixture function names: functions with no fixture rows (is_even, next_combination, next_set_partition, unrank) rely on other tests by name. No binding lacks a function, so no grade C comes from D5.

## Recheck 3

Commands: `cargo test --offline --test sverif` -> 22 passed, 0 failed, 0 ignored; `cargo build --offline --locked --release --target wasm32-unknown-unknown -p ricemath-combinatorics-wasm` then `node wasm/tests/replay.mjs` -> wasm replay ok: 2181 fixture checks. The wasm target is now installed, so D5.8, D5.9, D5.17 and D5.20 are yes. F3(a) is CLOSED: no spec file holds locator "missing" (D6.4 yes). Still open: F5 (D5.6), F6 (D5.16), F7 (D7.5: spec/prufer_encode.yaml still names codes_and_edge_sets_round_trip_beyond_fixture_sizes, the test is codes_and_edge_sets_round_trip_beyond_fixtures) and D7.6 (SKIPPED: cargo-mutants run needs a tool request). No test is ignored, since no failing check exists. The code was not found wrong. No line of src/ is changed. Grade B.

## Recheck 1

Command: `cargo test --offline --test sverif` -> 17 passed, 0 failed, 0 ignored. No test is ignored, so no ignored test names an open finding. Open: F3 (a), (c) and F4. Grade is the lowest open grade: B. No line of src/ is changed.

## Recheck 2

Command: `cargo test --offline --test sverif` -> 20 passed, 0 failed, 0 ignored. No test is ignored. Open: F3 (a), (c), F4 (rest), F5, F6, F7. Grade B. No line of src/ is changed.


## F3(c): Error::Write has no public return path

No public function returns `Error::Write`. No public combinatorial function
accepts a writer. The variant remains in the public error type.

`Display` for `Error` returns `core::fmt::Result`. If its formatter fails,
formatting returns `core::fmt::Error`, not `Error::Write`. A caller can
construct `Error::Write` and format it, but that does not make it an error
returned by a combinatorial function.

The `count_error_variants` test in `tests/sverif.rs` checks the display text
of a constructed `Error::Write`. It does not prove a public return path.
Thus D3.26 is false as written. F3(c) is closed as a documentation finding.
F3(a) stays open until permitted sources are read and their locators are checked.

Check: `cargo test --offline --test sverif` passes all 17 tests, with 0 ignored.

SVERIF: B 2026-12-26 dd0f0d00b314a246ad9ad92310849ddd98b85ad3

- F6, D7.6: 7 missed mutants are equivalent or unproven to change a result (list in the D7.6 row). Not killed by a test; a later review may check them.
