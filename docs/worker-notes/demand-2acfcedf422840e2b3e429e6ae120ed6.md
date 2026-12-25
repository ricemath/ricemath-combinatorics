# Worker notes: COMBINATORICS-FUNCTIONS-IN-XLL (continuation)
- Plan: check what the branch already has (udf_list.h, harness.c, docs/excel-xll.md show permutation_rank/unrank work).
- Find gaps against the packet: replay.c spec for permutation_unrank, coverage test for excel-xll folder, functions.md, CHANGELOG line.
- Run tools/gate.sh (or the XLL steps) and fix failures.
- 2026-12-25T14:09:57Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: docs/worker-notes/demand-2acfcedf422840e2b3e429e6ae120ed6.md.
- Added tests/xll_coverage.rs (header vs udf_list.h coverage). Next: run it, commit, decide on COBOL gate blocker.
