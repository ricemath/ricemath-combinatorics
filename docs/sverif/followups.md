KEY_TAIL: SVERIF-FIX-R3-1-SPEC-TEST-NAME
TITLE: Combinatorics docs: fix the test name in spec/prufer_encode.yaml
SIZE: m
DEPENDS_ON: none
TEXT: Finding F7 of docs/sverif/report.md (statement D7.5). No test is ignored. The spec names codes_and_edge_sets_round_trip_beyond_fixture_sizes; the test in tests/tree.rs is codes_and_edge_sets_round_trip_beyond_fixtures. Files it may change: spec/prufer_encode.yaml, docs/sverif/report.md. Limits: no change to src/. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given spec/prufer_encode.yaml, when each test name is read, then each name exists as a function under tests/.
2. Given the head, when `cargo test --offline --test sverif` runs, then 0 tests fail and 0 are ignored.

KEY_TAIL: SVERIF-FIX-R3-2-BINDING-DOCS
TITLE: Combinatorics docs: wasm unsafe note and Python name asymmetry
SIZE: m
DEPENDS_ON: none
TEXT: Findings F5 (D5.6) and F6 (D5.16) of docs/sverif/report.md. No test is ignored. State in the wasm module doc that the 5 exports use `#[unsafe(no_mangle)]` and no other unsafe code, and state the rank and permutation_rank name asymmetry in the Python module docstring. Files it may change: wasm/src/lib.rs (comments only), python/pyrmathcombinatorics/__init__.py (docstring only), docs/sverif/report.md. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given wasm/src/lib.rs, when its module doc is read, then it names the 5 `no_mangle` exports as the only unsafe use.
2. Given the Python module docstring, when it is read, then it states that `rank` and `permutation_rank` are the same function.
3. Given the head, when the gate runs, then no test changes its result.

KEY_TAIL: SVERIF-FIX-R3-3-MUTANTS-REQUEST
TITLE: Combinatorics SVERIF: mutation run over src/ for D7.6
SIZE: m
DEPENDS_ON: none
TEXT: Statement D7.6 of docs/sverif/report.md is SKIPPED: cargo-mutants needs a tool request. Ask for the run, then record the missed mutants in the report. Files it may change: docs/sverif/report.md, tests/sverif.rs. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the mutation outcomes, when the report is read, then D7.6 is yes or no with the count of missed mutants.
2. Given a missed mutant, when it is found, then a test in tests/sverif.rs kills it or the miss is named by a finding.
