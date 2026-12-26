KEY_TAIL: SVERIF-FIX-1-COMBINATION-RANK-U128
TITLE: Combinatorics fix: combination_rank gives Overflow too early near the u128 limit
SIZE: m
DEPENDS_ON: none
TEXT: Finding F1 of docs/sverif/report.md. The helper `binomial` in src/combination.rs multiplies before it divides, so combination_rank(130, 0..65) gives Overflow although C(130, 65) fits in u128. Turn on the ignored test `combination_rank_near_the_u128_limit` in tests/sverif.rs (remove its ignore line). Files it may change: src/combination.rs, tests/sverif.rs, tests/combination.rs, CHANGELOG.md. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given n = 130 and items 0..65, when combination_rank runs, then it returns Ok with the value of Python math.comb.
2. Given C(n, k) just above 2^128 (n = 135, k = 67), when combination_rank runs, then it returns Overflow.
3. Given combination_unrank with the same n, when the rank is from combination_rank, then the items come back.
4. Given the head, when `cargo test --offline --test sverif` runs, then no test is ignored.

KEY_TAIL: SVERIF-FIX-2-DOCS-AND-SPEC-GAPS
TITLE: Combinatorics docs: spec rule for len 0, citation locators and scope list
SIZE: m
DEPENDS_ON: none
TEXT: Findings F2 and F3 of docs/sverif/report.md. Say in spec/integer_partitions.yaml and in the doc of next_integer_partition what len = 0 gives. Add a list of upstream functions that are out of release 0.1 to the docs (not PLAN.md without owner leave). Files it may change: spec/integer_partitions.yaml, src/partition.rs (doc comment only), docs/, tests/sverif.rs. Limits: tests only for code; no behaviour change. Pass when: `tools/gate.sh` exits 0 and its last line is `GATE GREEN`.
CRITERIA:
1. Given spec/integer_partitions.yaml, when its range_note is read, then it states the result for len = 0.
2. Given next_integer_partition with len = 0, when it runs, then the result equals the stated rule (test partition_rules in tests/sverif.rs).
3. Given the docs folder, when it is read, then it lists the upstream functions that are not in release 0.1.
