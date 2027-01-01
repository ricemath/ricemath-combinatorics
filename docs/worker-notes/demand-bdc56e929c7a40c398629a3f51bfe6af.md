Read the plan and repository rules before changing the Blood library.
Check the offline compiler and unchanged benchmark baseline first.
Measure and profile before retaining any optimization; preserve Rust result bits.
Run focused checks and report any blocked tool or unrun check.
Checked unchanged Blood sources and created an isolated baseline copy; next run repeated benchmarks and replay profiles.
Added a division reconstruction test before implementation; baseline timing and allocation/line profiles are running offline.
Baseline: bracelet 28636–28897 ns, necklace 20537–21856 ns. All 64 pre-change tests passed. Added only a word-dividend fast path; wide fallback remains.
Line sampling is unavailable at perf_event_paranoid=4; both allocation profiles completed (40.7K allocations, zero copies). Waiting for word-path replay and paired benchmark results.
