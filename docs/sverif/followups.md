KEY_TAIL: SVERIF-FIX-R2-1-SPEC-LOCATORS
TITLE: Combinatorics docs: real citation locators in spec files
SIZE: m
DEPENDS_ON: none
TEXT: Finding F3 (a) and (c) of docs/sverif/report.md. No test is ignored. Replace locator "missing" in the spec files with real locators, and document that Error::Write has no public path. Files it may change: spec/, docs/. Limits: no change to src/. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given spec/*.yaml, when the locators are read, then none is "missing".
2. Given the docs, when Error::Write is looked up, then they say no public function returns it.
3. Given the head, when `cargo test --offline --test sverif` runs, then 0 tests are ignored.

KEY_TAIL: SVERIF-FIX-R2-2-RUN-SKIPPED-CHECKS
TITLE: Combinatorics SVERIF: run the skipped statements of F4
SIZE: m
DEPENDS_ON: none
TEXT: Finding F4 of docs/sverif/report.md (statements D4.4-D4.7, D4.14-D4.19, D5.x, D6.2, D7.5-D7.8). Run each with the oracle and record yes or no. Files it may change: docs/sverif/report.md, tests/sverif.rs, tools/sverif/fresh_points.py, tests/sverif/generated/fresh_points.tsv. Limits: tests only. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given the report, when the table is read, then no statement of F4 is SKIPPED without a tool reason.
2. Given a failing check, when it is found, then the test is ignored and named by a finding.
