"""Rewrite the SKIPPED rows of docs/sverif/report.md that the F4 recheck has run."""
import re
import sys

T = "tests/sverif.rs"
B = "needs a built binding run (Go, node or Python against the C library); no oracle runner for it in this offline session"
ROWS = {
    "D4.4": ("yes", f"{T} d4_4_to_d4_7_permutation_and_combination_properties: all pairs of permutations of n = 1..5"),
    "D4.5": ("yes", f"{T} d4_4_to_d4_7_permutation_and_combination_properties: cycle lengths sum to n, descend, parity matches"),
    "D4.6": ("yes", f"{T} d4_4_to_d4_7_permutation_and_combination_properties: order divides n!, p^order is identity, order(p) == order(inverse(p)), n = 1..5"),
    "D4.7": ("yes", f"{T} d4_4_to_d4_7_permutation_and_combination_properties: all (n, k) with n up to 12, ranks distinct and inverted"),
    "D4.14": ("yes", f"{T} d4_14_to_d4_18_necklace_and_prufer_properties: n = 1..12, k = 1..8"),
    "D4.15": ("yes", f"{T} d4_14_to_d4_18_necklace_and_prufer_properties: all words over 3 letters up to length 6, all rotations"),
    "D4.16": ("yes", f"{T} d4_14_to_d4_18_necklace_and_prufer_properties: all codes for n = 3..7"),
    "D4.17": ("yes", f"{T} d4_14_to_d4_18_necklace_and_prufer_properties: n^(n-2) codes accepted for n = 3..7"),
    "D4.18": ("yes", f"{T} d4_14_to_d4_18_necklace_and_prufer_properties: degree - 1 occurrences for n = 3..7"),
    "D4.19": ("yes", f"{T} d4_19_error_leaves_output_unchanged: inverse, compose, combination_unrank, unrank leave out unchanged"),
    "D5.2": ("yes", "capi/include header lines 12-18 list codes 0 to 5; RM_NULL_POINTER = 4 in capi/src/lib.rs:24"),
    "D5.3": ("SKIPPED", B),
    "D5.4": ("SKIPPED", B),
    "D5.6": ("no", "F5: `grep -rn 'unsafe' wasm/src` -> `#[unsafe(no_mangle)]` on the 5 exports (wasm/src/lib.rs:356, 365); no wasm_bindgen; the exports need it, the module doc says no unsafe function"),
    "D5.8": ("SKIPPED", B),
    "D5.9": ("SKIPPED", B),
    "D5.11": ("SKIPPED", B),
    "D5.12": ("SKIPPED", B),
    "D5.15": ("SKIPPED", B),
    "D5.16": ("no", "F6: python/pyrmathcombinatorics/__init__.py exports `rank` and the alias `permutation_rank` (line 188); the module docstring does not state the name asymmetry (python/README.md line 65 does)"),
    "D5.17": ("SKIPPED", B),
    "D5.19": ("yes", "`grep -rn pyo3 --include=*.toml .` -> no output: pyo3 is not present, not a finding; PLAN.md Rows 5 names C library, wasm, Python"),
    "D5.20": ("SKIPPED", B),
    "D6.2": ("yes", "`grep -n unchanged src/*.rs` -> each function with an out or items argument says so (arithmetic, combination, necklace, partition, permutation, tree)"),
    "D7.5": ("no", "F7: spec/prufer_encode.yaml names codes_and_edge_sets_round_trip_beyond_fixture_sizes; tests/tree.rs:34 is codes_and_edge_sets_round_trip_beyond_fixtures. spec/inverse.yaml and spec/prufer_encode.yaml also hold two names in one `what`; each name exists. 28 other names exist"),
    "D7.6": ("SKIPPED", "a review of each test body is not done here; cargo-mutants is not available offline"),
    "D7.7": ("SKIPPED", "the fresh itertools points for next_combination and next_set_partition are not added here"),
    "D7.8": ("SKIPPED", "`bash tools/gate.sh` was not run to its end in this session; see Recheck 2"),
}
path = "docs/sverif/report.md"
text = open(path, encoding="utf-8").read()
for sid, (res, ev) in ROWS.items():
    text, n = re.subn(rf"^\| {re.escape(sid)} \| SKIPPED \|.*$", f"| {sid} | {res} | {ev} |", text, flags=re.M)
    if n != 1:
        sys.exit(f"row {sid}: {n} matches")
open(path, "w", encoding="utf-8").write(text)
