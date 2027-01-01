# Blood performance baseline

This developer page records the unchanged Blood library.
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
