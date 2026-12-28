# COMBINATORICS-SVERIF-4-RECHECK-3

Recheck every finding in docs/sverif/report.md graded below A, and every SKIPPED or no statement, after the R3 fix rows.

Plan: read AGENTS.md, PLAN.md, dod.md, report.md, followups.md; rerun ignored sverif tests and skipped checks; close findings whose tests pass; rewrite report grade line and followups.md; keep gate green. Do not change src/ or other Limits paths. Do not fix code if a check shows it is wrong.

Next: read the report and current test ignores.
Checked ignores (none), mutant outcomes (9 missed), wasm doc, Python docstring, spec test names, Error::Write, locators.
cargo test --offline --test sverif: 23 passed. --ignored: 23 filtered out.
Sympy gray matches 44/44 fresh points. Prufer(edges) matches 20/20. Prufer(*edges) still errors.
Seven missed mutants do not change results (parity proof, self-compare, exhaustive least-rotation and growth strings). Two are killed by d7_6.
Next: write report grade A and followups, then run the gate.
Report and followups written: grade A, no open finding, no ignored test. Next: tools/gate.sh with the task TMPDIR.
Gate failed at wasm npm pack: the home npm cache is not writable (EACCES). Rerun with the npm cache inside target/sverif-cache. The pack destination already used the task TMPDIR.
In-repo TMPDIR fails the package step: cargo treats the unpacked crate as a workspace member. That matches the old report. Next: gate with the cache in target/sverif-cache and the temporary folder outside the workspace, and without forced color.
Gate reached Ada gnatprove and stopped: semaphore permission denied. This process cannot create a semaphore. Report grade A and followups are written. No src change. Stop.
- 2026-12-28T03:34:53Z launcher: no commit for 61 s; 93 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:35:54Z launcher: no commit for 61 s; 154 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:36:56Z launcher: no commit for 60 s; 216 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:37:57Z launcher: no commit for 60 s; 277 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:38:58Z launcher: no commit for 60 s; 338 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:39:58Z launcher: no commit for 60 s; 399 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:40:59Z launcher: no commit for 60 s; 459 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:42:00Z launcher: no commit for 60 s; 520 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:43:01Z launcher: no commit for 60 s; 582 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:44:02Z launcher: no commit for 60 s; 642 s elapsed. Files changed so far: docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:46:36Z launcher: no commit for 60 s; 796 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:47:37Z launcher: no commit for 60 s; 857 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:49:08Z launcher: no commit for 60 s; 949 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:50:09Z launcher: no commit for 60 s; 1009 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:51:10Z launcher: no commit for 60 s; 1070 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:52:11Z launcher: no commit for 60 s; 1131 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:53:42Z launcher: no commit for 60 s; 1223 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:54:45Z launcher: no commit for 61 s; 1285 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:55:46Z launcher: no commit for 60 s; 1346 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:56:47Z launcher: no commit for 60 s; 1407 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
- 2026-12-28T03:57:49Z launcher: no commit for 61 s; 1469 s elapsed. Files changed so far: docs/sverif/followups.md, docs/sverif/report.md, docs/worker-notes/demand-ec13a5c4f32d4ce7a4676b13fd51a74d.md.
