# Random input check

The gate draws new scalar C inputs on each run. It prints the seed first.
It calls the C library with Python `ctypes`. It checks the number forms against
the plain function at the same inputs. This is not an independent calculation
of the plain function. A later check can use the table for that purpose.

Run these commands from the repository root:

```sh
cargo build --offline --locked --release --manifest-path capi/Cargo.toml
python3 -I tools/random_check.py --self-test
python3 -I tools/random_check.py --table /tmp/random.tsv
RICEMATH_RANDOM_SEED=123 python3 -I tools/random_check.py --table /tmp/repeat.tsv
```

Use the seed in a failure line to repeat that run. Use the same library,
header, lists and count. The default count is 200 per function. Set `--count N`
to change it. An unset seed uses `secrets.randbits(63)`. A fixed seed gives
the same output and table. `RICEMATH_COMBINATORICS_LIB` can name a library.
Without it, the tool loads the platform library in `target/release/`.
A missing library, missing tool or empty table is an error.

The tool reads all C prototypes in `capi/include/ricemath_combinatorics.h`.
It accepts scalar integers, float, double, ratios and uncertain values.
The present header has two eligible functions: `gray_encode` and `gray_decode`.
The other calls use arrays or a two-word u128 structure. The tool checks that
`tools/random_inputs.d/not-drawn.tsv` lists each excluded call and its reason.
No floating point form is present in this header. The self-test uses a C ABI
stand-in to check those forms and to inject wrong results and error statuses.

Input sources have this order:

1. `tools/random_inputs.d/ranges.tsv`: function, input, low, high and kind.
   Kinds are `real`, `log` and `integer`. The reason and check columns describe
   the valid domain and the check. The Gray ranges cover all uint64 values.
2. The example in `docs/number-forms.tsv`, or its module lists if absent.
   Real inputs use a factor from 1/4 to 4, uniform in the logarithm.
   Integer inputs keep the example value.
3. A scalar `example:` in `spec/functions/NAME.yaml` or `spec/NAME.yaml`.
   Examples use Python literal scalars, lists or tuples.

A function with no input source is counted and named. It is not an error.
A rejected case gets at most 20 redraws. If no draw succeeds, the check fails.
Use ranges that keep linked arguments valid. Never change a range or limit
to conceal a wrong result.

The limits are named constants in the tool. Rounded f32 forms must match the
bits of the plain result at the rounded inputs, rounded once to f32. Native
f32 forms use relative error at most 1e-4. Uncertain values must match the
plain result bits. Standard uncertainty must be finite and nonnegative.
Input standard uncertainty is the absolute input value times 10^-6 to 10^-2.
Ratio inputs use numerators up to 1000 in magnitude and denominators 1 to 1000.
Integer forms use small whole numbers. Rounded forms must match plain result
bits. Exact forms use relative error at most 1e-9 or absolute error at most
1e-12. Signed zero bits matter for rounded results.

Each failed comparison prints the seed, function, inputs in 17-digit decimal
and hexadecimal bits, both results, difference and limit. The last line gives
the repeat command. The process exits 1. A good run ends with the case and
function counts and `0 failures`.

`tools/random_inputs.d/findings.tsv` holds unresolved faults. Its columns are
function, seed, inputs, actual and expected. Listed functions are left out.
Each run prints `open findings: N`. Keep the seed and both results when a new
fault cannot be fixed in a small generated form or C layer change. Do not edit
fixtures. The initial findings list is empty.

The table starts with `# seed N`. Each later line has the C function name
without the library prefix, one cell per input, and the result. Tabs separate
cells. Both plain calls and form calls are present. Cell formats are:

| Kind | Cell |
|---|---|
| double | `d:` and 16 hexadecimal digits |
| float | `f:` and 8 hexadecimal digits |
| integer | `i:` and a decimal integer |
| ratio | `r:num/den` |
| uncertain | `u:d:HEX,d:HEX` for value and standard uncertainty |

Hexadecimal cells store IEEE bits, with the most significant digit first.
The gate part `tools/gate.d/40-random-inputs.sh` writes its table in a temporary
directory. It requires Python and verifies that the table has a data row.

## Independent references

`python3 -I tools/random_check.py --reference` draws new inputs as above and
compares each Rust result with a calculation that the Rust code did not make.
The tool imports a program of `tools/oracle/` as a module and calls a function
of it. It compares the result at 50 digits with mpmath 1.3.0 (Python integers
are exact). The tool needs mpmath: without it the line
`MISSING TOOL: mpmath (version 1.3.0)` and exit code 1 follow, never a skip.

`tools/random_reference.d/PROGRAM.tsv` has one line for each function. Columns:
function, program file, callable, order of the arguments, relative limit,
absolute limit and source. The limit is the limit of the stored-table test.
A line with the program `none` gives the reason in the source column.
`tools/random_inputs.d/ranges-PROGRAM.tsv` files may add ranges. A function in
`findings.tsv` is left out and counted. Each run prints
`reference: A functions, none: B, no line: C, open findings: D`.
`--complete` fails when a drawn function has no line. The gate part
`tools/gate.d/41-random-reference.sh` runs `--reference --complete`.

Present counts: reference 2 (`gray_encode`, `gray_decode`), none 0,
open findings 0. The other functions of the header are not drawn.
