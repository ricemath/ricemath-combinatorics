# Blood performance report

This developer page records the baseline, changes and final integration checks.
It is not a user page. Timing is not a gate condition.

## Environment and method

Measured on 2027-01-01 with `blood 0.0.25 (store vintage #e480e909)`.
The operating system was Ubuntu 26.04.1 LTS. The architecture was x86_64.
Both runs used the same processor and operating system. Blood used `-O3`.
Other work shared the processor. These numbers are a noisy starting baseline.
They do not show a change in library speed.

Each benchmark has the required `mut b: std.perf.Bencher` parameter and a
`u64` return. Each step starts with the same input. A scalar input goes through
`black_box()`. A wrapping checksum keeps the computed output alive.
For buffer operations, timing includes buffer creation, reset and disposal.
Slice input creation is also inside the loop. These are small end-to-end cases,
not isolated measurements of each library instruction.
Explicit error variants return the largest `u64` if a fixed valid input fails.
No benchmark asks for a host capability.

## Repeat the measurements

Make a disposable work copy under `target/`. Exclude every `.blood` directory
when copying `blood/`. Run the commands from the copied workspace root.
Keep compiler stores and measurement files in that copy. Do not commit them.
Use the same compiler, processor and command options for comparisons.

Set these limits before every Blood command in this section:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
```

Then run:

```sh
nice -n 10 blood --version
nice -n 10 blood check bench
nice -n 10 blood bench bench --save before
nice -n 10 blood bench bench --save before-repeat
```

These two final runs used the default sample and warmup settings.
An earlier trial preceded the explicit error handlers and is not in the table.
After a later library change, use the same copy and inputs:

```sh
nice -n 10 blood bench bench --compare before
nice -n 10 blood bench bench --save after
```

The gate runs `blood check bench`. It runs no benchmark, profile, time comparison
or timing limit. Run `node blood/bench/test_bench.mjs` from the repository root
to check coverage, table inputs and the compile-only gate command.

## Baseline measurements

All numbers below are median nanoseconds per iteration from the two final runs.
The range is the smaller through larger median. Ranges are shown for every row,
including every difference above 10 percent. No single speed number is selected.
Peak RSS was 2.1 MiB, except for set partition unrank at 2.2 MiB.

| Function | Run 1 | Run 2 | Observed range |
|---|---:|---:|---:|
| bracelet_count | 32199 | 26730 | 26730–32199 |
| combination_rank | 881.8 | 806.9 | 806.9–881.8 |
| combination_unrank | 3004.5 | 3711.3 | 3004.5–3711.3 |
| compose | 53.27 | 56.35 | 53.27–56.35 |
| cycle_type | 55.17 | 52.57 | 52.57–55.17 |
| gray_decode | 3.93 | 3.58 | 3.58–3.93 |
| gray_encode | 3.33 | 3.15 | 3.15–3.33 |
| inverse | 37.17 | 31.55 | 31.55–37.17 |
| inversions | 3.24 | 4.67 | 3.24–4.67 |
| is_even | 5.52 | 8.03 | 5.52–8.03 |
| least_rotation | 25.34 | 23.16 | 23.16–25.34 |
| necklace_count | 15626 | 27734 | 15626–27734 |
| next_combination | 27.12 | 25.76 | 25.76–27.12 |
| next_integer_partition | 26.51 | 30.96 | 26.51–30.96 |
| next_necklace | 66.37 | 68.96 | 66.37–68.96 |
| next_permutation | 17.26 | 26.29 | 17.26–26.29 |
| next_set_partition | 15.98 | 28.25 | 15.98–28.25 |
| order | 684.6 | 956.0 | 684.6–956.0 |
| prufer_decode | 69.01 | 110.5 | 69.01–110.5 |
| prufer_encode | 169.3 | 140.7 | 140.7–169.3 |
| rank | 2.80 | 3.32 | 2.80–3.32 |
| set_partition_rank | 448.3 | 605.9 | 448.3–605.9 |
| set_partition_unrank | 502.0 | 966.2 | 502.0–966.2 |
| unrank | 1845.9 | 2349.2 | 1845.9–2349.2 |

## Coverage and exclusions

All 24 public computing functions have a benchmark. This includes functions
that write a result to a caller buffer. No computing function is excluded.
`Error.message` formats errors; it is not a computing function. `Wide` is a type,
not a public function. Its private arithmetic helpers are measured through the
public functions that call them.
The `_ratio`, `_i64`, `_u` and `_propagate` forms remain absent from Blood.
They require the shared number types as a Blood package.
There are no `Not ported` source entries, before or after this change.

The comment before each benchmark names its exact input from
`examples/blood_table.rs`. `rank` and `unrank` use the table names
`permutation_rank` and `permutation_unrank`. The coverage test checks membership
in the table. No expected result is copied or typed into the benchmark.
These small cases do not cover the full input-size range, failure costs or
throughput with caller buffers reused across calls.

The unchanged replay has 24 computing functions plus `Error`: 25 names,
3896 compared lines and 63 live Blood tests. The Blood gate replay also rejects
a missing row, a duplicate row, a changed bit, an unknown name and absent
functions. All these checks pass with the new workspace member.

## Measured hotspots

The slowest benchmark cases are bracelet count and necklace count at `12;1000`.
Combination unrank and permutation unrank follow. The count cases cost tens of
microseconds; the unrank cases cost a few microseconds. These are the first
candidates for a later change. The library has not been changed for this task.

## Replay profiles and limits

Use the same disposable workspace as the benchmarks. Generate the table outside
Blood with `cargo run --offline --locked --quiet --example blood_table` from the
repository root. Save that command's output as `target/blood/table.tsv`.
For the work copy at `target/blood-baseline/work`, run:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
nice -n 10 blood profile check.main --lines --alloc --runs 2 -- ../../blood/table.tsv
nice -n 10 blood profile check.main --alloc --runs 2 -- ../../blood/table.tsv
```

The combined line and allocation command ran the replay, with a wall median of
117.25 ms over two measured runs and one warmup. It reported 40.7K allocations,
20.2 MiB allocated and zero buffer copies. This includes text parsing, inventory
construction and formatting. It is not a library-only allocation count.

The largest named runtime allocation site was `std.split_single_byte` at
`std/text/split.blood:71`: 7432 allocations and 1.1 MiB. The next named sites were
`check.inventory` at `check/cases.blood:736` (one allocation, 781.3 KiB),
`check.text` at `check/main.blood:18` (20 allocations, 518.1 KiB), and
`std.bytes.Bytes.with_capacity` at `std/bytes.blood:46` (one allocation, 417.5 KiB).
The profiler grouped 30028 allocations and 16.6 MiB under `<overflow>` because
its site table was full or reached its 64 KiB cap. These figures cannot attribute
all allocations to individual functions.

The allocation-only command exited zero. Its wall median was 99.55 ms, with
the same rounded allocation totals and zero buffer copies. These wall medians
span 99.55–117.25 ms; the commands have different sampling options.

Line sampling was attempted, but the command exited 1 with
`profiler_unavailable`. The kernel has `kernel.perf_event_paranoid=4`.
The diagnostic said `perf record exited with status 255: Missing support for
build id in kernel mmap events.` It tried `--all-user --user-callchains` and
`cpu-clock:u`. The alternate `libprof.so` sampler was also absent.
No sampled line hotspot is claimed. Repeat line profiling on a system that
permits sampling. No system setting was changed and no tool was installed.
This is an environment limit, not a suspected compiler fault.

## Validation

The isolated Blood gate step passed. It checked the workspace and benchmark
member, ran 63 live tests, found zero Blood lint findings, compared all 3896
replay lines, rejected corrupt replay tables and checked the example output.
The Node coverage and boundary tests each completed in less than one minute.
The library sources, replay inputs and existing omission entries were preserved.
No new compiler fault section was needed.

The Rust workspace test command ran to completion. Four tests in
`tests/lint_script.rs` failed while setting up temporary Git repositories:
`clean_branch_names_no_language`, `finding_exits_1_and_names_the_language`,
`missing_tool_is_an_error` and `new_file_that_is_not_in_git_lints_only_its_language`.
The launcher Git wrapper could not find `bin/bounded_shim.py` in those temporary
folders. The other workspace targets passed. No test was changed for this limit.
Formatting, Clippy, page checks, language function lists, generator checks,
exact-number checks and the lint standard checker passed.

The complete repository gate and coverage jobs were not run in this session.
The task reserves them for merge tests. Other-language build and lint steps were
not run; this task changes no implementation in those languages.

## Measured library changes

This section measures the optimization task on the unchanged predecessor in
an isolated copy at `target/blood-opt/work`. Both library files in that copy
matched the base before the first timing run. No earlier timing was substituted
for a local baseline. The compiler version, operating system, architecture,
limits and offline settings were the same as above. Benchmark inputs, workload
checksums and coverage were unchanged. All measurements used default settings.

The commands were run in this order:

```sh
nice -n 10 blood bench bench --save before
nice -n 10 blood bench bench --save before-repeat
nice -n 10 blood profile check.main --lines --alloc --runs 2 -- ../table.tsv
nice -n 10 blood profile check.main --alloc --runs 2 -- ../table.tsv
# Add the word-dividend fast path; run tests and replay.
nice -n 10 blood bench bench --compare before --save word-path
nice -n 10 blood bench bench --compare before --save word-path-repeat
# Use fallback expressions for necklace failures; run tests and replay.
nice -n 10 blood bench bench --save after
nice -n 10 blood bench bench --save after-repeat
```

Use the memory limit and offline environment stated above for every command.
`blood --version` returned `blood 0.0.25 (store vintage #e480e909)`.
The line profile exited 1 because kernel sampling was unavailable. Its complete
sampling diagnostic was the same as the environment limit above. It still
reported a 104.74 ms wall median and allocation totals. The allocation-only
profile exited zero with a 120.38 ms wall median. Both reported 40.7K allocations,
20.2 MiB allocated and zero buffer copies. The largest named site was still
`std.split_single_byte`, with 7432 allocations and 1.1 MiB. The site table still
had an overflow bucket. These profiles do not establish a library allocation
hotspot. No line-level timing or allocation reduction is claimed.

The slowest end-to-end cases were the count functions. Inspection showed that
their remainder products repeatedly used 128-step long division even when the
product fitted in one word. The first change tests `a.hi == 0` and uses native
word quotient and remainder in that case. The nonzero-divisor assertion and
all wide-value steps remain. No operation can overflow in the new path.
The dividend, divisor and mathematical quotient are unchanged. No floating-point
operation, overflow policy or public signature changed.

After this change alone, bracelet count measured 1521.3–1845.2 ns and necklace
count measured 1161.0–1202.3 ns. These ranges are far below the baseline ranges
in the table below. Combination unrank measured 242.3–262.5 ns and permutation
unrank measured 52.80–59.48 ns. These callers also use the division helper.
This is the retained speed change. It removes the long-division loop for word
inputs, rather than relying on a small timing difference.

The second change replaces four explicit `Option` matches in `necklace_term`
with `?? { fail .Overflow { ... } }`. It retains the same failure construction,
operation sequence and propagation through `fails` and `?`. Error text is cloned
only on the failure path. The input buffers elsewhere already borrow slices;
no new ownership transfer, buffer reuse or service effect was needed here.
These pure functions do not take a caller-provided service. No `needs` or
`provide` was added. The fallback form follows the compiler's effects and style
guides. No extra speed gain is assigned to that change: timing and code layout
vary too much to separate it from the division change.

### Paired median timings

Units are ns per iteration. Each pair is shown as its observed range, including
every difference above 10 percent. The columns retain both measured medians.
Peak RSS was 2.1 MiB, except for set partition unrank at 2.2 MiB.

| Function | Before 1 | Before 2 | Before range | After 1 | After 2 | After range |
|---|---:|---:|---:|---:|---:|---:|
| bracelet_count | 28897 | 28636 | 28636–28897 | 1147.2 | 1030.7 | 1030.7–1147.2 |
| combination_rank | 1240.3 | 976.5 | 976.5–1240.3 | 105.5 | 66.86 | 66.86–105.5 |
| combination_unrank | 2646.1 | 3221.5 | 2646.1–3221.5 | 272.1 | 208.7 | 208.7–272.1 |
| compose | 52.52 | 56.20 | 52.52–56.20 | 51.12 | 61.67 | 51.12–61.67 |
| cycle_type | 59.76 | 54.96 | 54.96–59.76 | 28.35 | 56.71 | 28.35–56.71 |
| gray_decode | 4.20 | 4.39 | 4.20–4.39 | 2.73 | 4.54 | 2.73–4.54 |
| gray_encode | 2.71 | 3.23 | 2.71–3.23 | 2.78 | 3.25 | 2.78–3.25 |
| inverse | 41.78 | 42.60 | 41.78–42.60 | 40.79 | 52.16 | 40.79–52.16 |
| inversions | 2.96 | 3.57 | 2.96–3.57 | 3.78 | 2.94 | 2.94–3.78 |
| is_even | 7.58 | 6.24 | 6.24–7.58 | 7.38 | 7.49 | 7.38–7.49 |
| least_rotation | 32.26 | 33.84 | 32.26–33.84 | 34.06 | 52.93 | 34.06–52.93 |
| necklace_count | 21856 | 20537 | 20537–21856 | 1173.2 | 836.9 | 836.9–1173.2 |
| next_combination | 29.83 | 25.52 | 25.52–29.83 | 28.37 | 31.10 | 28.37–31.10 |
| next_integer_partition | 24.95 | 26.07 | 24.95–26.07 | 29.21 | 14.64 | 14.64–29.21 |
| next_necklace | 64.93 | 60.21 | 60.21–64.93 | 56.12 | 43.49 | 43.49–56.12 |
| next_permutation | 27.51 | 17.28 | 17.28–27.51 | 24.81 | 16.52 | 16.52–24.81 |
| next_set_partition | 19.34 | 28.32 | 19.34–28.32 | 29.31 | 19.33 | 19.33–29.31 |
| order | 929.2 | 924.8 | 924.8–929.2 | 52.24 | 41.74 | 41.74–52.24 |
| prufer_decode | 116.7 | 72.43 | 72.43–116.7 | 76.14 | 98.72 | 76.14–98.72 |
| prufer_encode | 147.0 | 136.0 | 136.0–147.0 | 121.1 | 68.05 | 68.05–121.1 |
| rank | 2.65 | 2.80 | 2.65–2.80 | 2.95 | 2.86 | 2.86–2.95 |
| set_partition_rank | 309.5 | 283.0 | 283.0–309.5 | 516.5 | 509.2 | 509.2–516.5 |
| set_partition_unrank | 665.9 | 722.7 | 665.9–722.7 | 728.7 | 721.9 | 721.9–728.7 |
| unrank | 1895.6 | 2137.0 | 1895.6–2137.0 | 62.63 | 42.44 | 42.44–62.63 |

Do not infer gains for unrelated callers from this table. In particular, set
partition rank got slower in these runs even though its implementation and
arithmetic helpers were unchanged and it does not call division. The processor
was shared. Code layout and system noise are possible causes; this table does
not establish which. The count and unrank improvements are much larger than
the observed ranges. No speed change below that noise was retained. No
intentional slowdown was accepted for clarity. The fallback-expression change
has no separate speed claim.

### Unsuccessful trials and remaining scope

`--compare before` was attempted after both kinds of change. The benchmark
command printed timings, then exited 1 on iteration-dependent checksum
mismatches. The combined compare/save commands did not write their save tags.
The separate `--save after` and `--save after-repeat` commands both succeeded.
The complete minimal reproducer and workaround are in
`COMPILER-BUGS.md`, section "Calibrated benchmark checksums reject unchanged work".
Numerical equality is checked by replay, not these iteration checksums.
Line sampling was also unsuccessful due to the kernel restriction.

No inline, cold, SIMD, thread, buffer or allocation change was tried without
measurement evidence. No speed trial was retained solely for a small timing
difference. The work stayed below 3000 changed lines and 30 files. No module
was stopped at that ceiling. Arithmetic, combination, gray, partition,
permutation and tree source files were left unchanged. Their callers benefit
where they use word division. Larger input sizes and full-width division
remain candidates for later measurement. There are still no new `Not ported`
entries. All 24 computing functions retain their names and signatures.

### Checks after each kind of change

The added `wide divmod word boundary reconstruction` test first passed on the
unchanged implementation. It checks 84 combinations of word and wide values,
divisor boundaries, remainder bounds and exact reconstruction. It adds no
fixture value. After the fast path, 64 tests passed and replay compared 3896
lines. After the fallback-expression change, 64 tests passed and replay again
compared 3896 lines. Existing overflow, large-count and invalid-input checks
were preserved. No Rust source, expected result or table input was changed.

A further control restored only the two library files from the unchanged base
in the same disposable copy, then reapplied the changes. It ran
`blood bench bench --save control-before`,
`blood bench bench --save control-after` and
`blood bench bench --compare before`, each with `nice -n 10` and the same limits.
The control count medians were 37306 then 1294.1 ns for bracelets and 13044 then
780.8 ns for necklaces. The final comparison measured 1534.3 and 1374.7 ns,
respectively, before the same checksum refusal. Across all final-code timing
runs, bracelets span 1030.7–1534.3 ns and necklaces span 780.8–1374.7 ns.
Across all unchanged controls they span 28636–37306 ns and 13044–21856 ns.
The division gain survives these wider ranges. Set partition rank measured
290.2 then 306.1 ns in the control, but 612.1 ns in the final comparison.
Its final-code range is 306.1–612.1 ns. This supports reporting the variation
rather than assigning the earlier slowdown to the source change.

The fresh final native workspace executed all 64 tests without cached cases.
Workspace and benchmark compilation passed. Blood lint found zero findings.
The replay compared 3896 lines and rejected all seven corruption cases.
The example compiled and its output matched the user page. Native boundary,
public-name, benchmark coverage and their mutation checks passed. The page,
language list, spec, number-form, C, PHP and MEX generator checks passed.
Rust formatting, Clippy, source bibliography and lint checks passed.
The full gate and coverage were not run: this session permits focused checks
only and reserves those runs for merge tests. Other language runtime gate
steps were not run because their sources and interfaces were unchanged.
The Rust workspace run again had only the four existing `lint_script` temporary
Git setup failures described above. No test or protected file was changed to
hide that environment failure. No new compiler code-generation fault was found.

## Integration measurements

These measurements repeat the full comparison on 2027-01-01. They use
`blood 0.0.25 (store vintage #e480e909)`, Ubuntu 26.04.1 LTS and x86_64.
Both versions ran on the same processor with default benchmark settings.
No earlier timing was used as this comparison's baseline. Other work shared
the processor. The ranges below retain variation between repeated runs.

The work copy is `target/blood-release/work`. Copy the final Blood workspace
there without compiler stores. Restore `combinatorics/wide.blood` and
`combinatorics/necklace.blood` from the unchanged predecessor commit
`3951fb09b0c0a1e2c5fd95d86380d740f1505112` before the first run.
Keep the final benchmark package, inputs and checksum code in both versions.
After the two before runs, copy those two optimized files from `blood/` into
the work copy. All generated measurement artifacts stay in the work copy.

Run from that copy with these limits for every Blood call:

```sh
ulimit -v 8388608
export BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1
nice -n 10 blood bench bench --save before
nice -n 10 blood bench bench --save before-repeat
# Restore the two optimized library files in this work copy.
nice -n 10 blood bench bench --compare before
nice -n 10 blood bench bench --save after
nice -n 10 blood bench bench --save after-repeat
```

The comparison printed timings and exited 1 with `CHECKSUM_MISMATCH`, as in
"Calibrated benchmark checksums reject unchanged work" in `COMPILER-BUGS.md`.
Each independent save exited zero. The table uses the `median_ns` fields from
those four compiler-generated saves. Units are ns per iteration. Every cell
shows the smaller and larger median, including differences above 10 percent.
The comparison command is a diagnostic trial, outside these saved pairs.

| Function | Before range | After range |
|---|---:|---:|
| bracelet_count | 18221.70–20716.52 | 1687.74–1827.22 |
| combination_rank | 721.62–1013.27 | 111.08–131.96 |
| combination_unrank | 3059.91–3798.12 | 317.31–407.49 |
| compose | 38.67–49.04 | 46.82–47.00 |
| cycle_type | 32.54–58.05 | 45.21–49.72 |
| gray_decode | 3.07–4.78 | 4.65–5.38 |
| gray_encode | 3.18–5.83 | 2.62–3.11 |
| inverse | 33.86–34.04 | 23.51–46.22 |
| inversions | 3.42–4.53 | 2.89–3.17 |
| is_even | 3.70–7.42 | 7.54–9.97 |
| least_rotation | 20.35–31.21 | 29.45–36.21 |
| necklace_count | 14873.82–22957.89 | 1248.81–1424.08 |
| next_combination | 20.10–24.59 | 27.87–29.66 |
| next_integer_partition | 17.26–26.56 | 28.16–32.12 |
| next_necklace | 43.72–85.02 | 49.83–77.04 |
| next_permutation | 17.01–31.31 | 23.95–37.94 |
| next_set_partition | 17.96–22.52 | 24.07–25.35 |
| order | 692.56–1114.70 | 46.30–54.91 |
| prufer_decode | 73.20–78.76 | 117.42–124.84 |
| prufer_encode | 75.83–78.68 | 139.23–139.99 |
| rank | 2.88–2.90 | 2.87–2.88 |
| set_partition_rank | 303.03–504.08 | 455.68–511.01 |
| set_partition_unrank | 755.40–897.48 | 530.03–795.95 |
| unrank | 1582.11–2150.98 | 59.51–64.26 |

The word-dividend fast path remains faster across these ranges. The conservative
before/after ratios are 10.0–12.3 for bracelet count, 10.4–18.4 for necklace count,
5.5–9.1 for combination rank, 7.5–12.0 for combination unrank, 12.6–24.1 for order
and 24.6–36.1 for permutation unrank. These are ratios of range endpoints,
not confidence intervals. No separate gain is assigned to the necklace fallback
expressions. That clarity change preserves the same error path.

Several unchanged callers measured slower, including `prufer_decode`,
`prufer_encode`, `is_even`, `next_combination`, `next_integer_partition` and
`next_set_partition`. Their implementations did not change. Other unchanged
functions have overlapping ranges. These shared-processor runs cannot identify
the cause. No slowdown was deliberately accepted for clearer code. No source
change is added for a difference below measurement noise. The earlier trial
and profiling limits above remain applicable. No computing function or module
was omitted because of the size limit. There are still 24 benchmark entries.

## Final integration verification

The isolated Blood step passed with Blood 0.0.25. It compiled the workspace and
benchmark member, executed 64 live tests, found zero Blood lint findings and
compared all 3896 replay lines. It rejected all seven corrupt replay tables.
The original 24 functions and `Error` remain in the replay. Tests and compared
lines did not decrease. The example output and public-name checks passed.
The benchmark test now checks that every selected function has a complete,
positive, ordered before/after range in the integration table.

Native boundary mutation tests rejected foreign declarations, manifest `ffi`,
foreign library builds and library paths. The missing-compiler case failed with
`MISSING TOOL: blood`. The gate still only compiles benchmarks. It runs no
benchmark, timing comparison or timing limit. No gate change was needed.
No public signature changed, so no caller or user-page signature edit is needed.
No new compiler fault section was added. The two existing sections remain
"Sequential for loops overflow the checker stack" and
"Calibrated benchmark checksums reject unchanged work".

The Rust workspace command `cargo test --workspace --offline -j 2 --no-fail-fast`
completed with one failed target: `tests/lint_script.rs`. Its four failures are
`clean_branch_names_no_language`, `finding_exits_1_and_names_the_language`,
`missing_tool_is_an_error` and
`new_file_that_is_not_in_git_lints_only_its_language`. A focused rerun reproduced
all four. The temporary Git setup cannot find `bin/bounded_shim.py` from the
launcher wrapper. The fifth test passed. All other workspace targets passed.
The tests and launcher tooling were not changed to hide this environment limit.

The focused generator, function-list, spec, bibliography, notices, page,
exact-number, fixture, Rust formatting, Clippy and lint-standard checks passed.
The basics check first failed because the generated bibliography page was
absent. It passed after `python3 -I tools/bibliography.py --write`.
The random-input checker self-test passed. The complete gate and coverage runs
are reserved for separate review. These results do not claim `GATE GREEN`.

### Separate review and unrun steps

The full `tools/gate.sh` run and coverage jobs were not run. Session rules
reserve them for merge tests. The review must use Blood 0.0.25, exit zero and
end with `GATE GREEN`. This remains unverified here.

The following gate steps were not run in full. They build, package or execute
unchanged language implementations, test target variants, or need artifacts
from those steps. They are left to separate review. The C header generator,
C page checker, MEX generator and random-input self-test did run as focused
checks, even where their full parent step is listed below.

- `C lint v1`.
- `C header is generated, smoke test and documented example`.
- `parts list and pkg-config file of the C package`.
- `Fortran binding: strict compile, fixture replay and documented example`.
- `COBOL binding: strict compile, fixture replay and documented example`.
- `Java 22 binding: strict compile, fixture replay and API docs`.
- `Java jar with the C library: replay from the jar with no library property`.
- `C# binding (net10.0): build with no package source, format check, fixture replay`.
- `C# package: pack for this platform, check the metadata, replay from the package`.
- `WebAssembly package: build the module, check the types, replay the fixtures under Node`.
- `Python package: bundle the C library and test the wheel offline`.
- `R package: build against the C library and replay the fixtures with testthat`.
- `package test: unpack the crate package and test it with no python3, node or git`.
- `validation report is made again and matches docs/validation-report.json`.
- `cargo test --no-default-features (no_std mode on the host)`.
- `cargo doc, warnings are errors`.
- `no_std build for a microcontroller target (thumbv7em-none-eabihf)`.
- `Excel: functions.json matches the JSDoc`.
- `Excel: eslint (typescript-eslint strict) and prettier --check`.
- `Excel: manifest check`.
- `Excel: custom functions under Node over the wasm module`.
- `Excel: add-in build`.
- `Go: build, standard library only (go/)`.
- `Go: gofumpt -l and goimports -l print nothing`.
- `Go: tests with the race detector, benchmarks once`.
- `Go: cross builds linux/arm64 darwin/arm64 windows/amd64 js/wasm, big-endian linux/s390x`.
- `Ada: required tools (a missing tool fails the gate with its name)`.
- `Ada: build, warnings are errors`.
- `Ada: gnatformat --check`.
- `Ada: gnatprove level 2, silver`.
- `Ada: AUnit tests (Float and Long_Float)`.
- `Perl: perl -c (perl/)`.
- `Perl: perltidy -st shows no change`.
- `Perl: tests under prove`.
- `XLL: capi static library (windows-gnu)`.
- `XLL: cross build with -Werror`.
- `XLL: clang-tidy and cppcheck`.
- `XLL: UDF harness under wine`.
- `MATLAB: generated files match the C header`.
- `MATLAB: miss_hit mh_style, mh_lint, mh_metric --ci (matlab/)`.
- `MATLAB: MEX gateway C lint`.
- `MATLAB: mkoctfile --mex build and Octave tests`.
- `Kotlin package tests`.
- `PHP package tests`.
- `Swift package tests`.
- `Visual Basic package tests`.
- `Random C inputs and number forms`.
- `Assistant catalogue: missing entries, examples and search`.

The combined optimization and integration change remains below 3000 changed
lines, 3000 added lines and 30 files. It has nine tracked changed files,
including the required session notes and two new files. No joined file is
tracked. The only production source changes are the predecessor's wide
division fast path and necklace fallback expressions. Rust, fixtures, replay
inputs, public signatures and other languages remain unchanged.
