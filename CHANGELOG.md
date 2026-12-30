# Changelog

## Unreleased

- Review gate: with `SKYBUILD_REVIEW_BASE` set to the base commit, `tools/gate.sh` runs only the steps of the languages that the change touches (`tools/gate_scope.py`); a failing step of that shorter gate makes the whole gate run. The merge gate runs every step.
- Verified a no_std path dependency build for `thumbv7em-none-eabihf` with default features disabled.
- Pages for Kotlin, PHP, Swift and Visual Basic say that the package is in preparation; the language line links to them and `tools/gate.sh` has a step for each.
- The C shared library records its short name, so a program that links with it on Linux or macOS finds it where it is installed, not in the build folder.
- The npm package examples run as written after `npm install`: the page imports `@ricemath/combinatorics` and reads `combinatorics.wasm` through `import.meta.resolve`. The gate runs each JavaScript example of the page against the packed package.
- Packages carry the licence texts: NOTICE lists the crates that compiled packages contain. The wheel, the npm package and the C archive ship NOTICE with the licence files.
- Fix early overflow in combination rank and unrank. Cancel factors before the binomial multiply so all counts that fit in `u128` can be used.

- User pages: each page has the language line, a `## Release notes` section and the footer with the licence links. Add `docs/pages/under-construction.md` and `go/README.md`. The README has Install, Quick start, Functions and Release notes. `tools/check_pages.py` checks the form of each page, and the gate runs it.
- `platform-tests.yml`: the Alpine job expands the `.crate` glob (`set +f` before the find, `set -f` only around the EXTRA_ARGS split) and prints the count on failure. The emulated job registers binfmt (`tonistiigi/binfmt --install all`) before the tests, and s390x and powerpc64le check that binfmt is version 8 or later. `tests/platform_tests_workflow.rs` runs the Alpine find with 0, 1 and 2 `.crate` files and checks the step order. The `.github` steps and the unpacked package in `src/` were already right and are unchanged.
- The gate and `platform-tests.yml` test the unpacked crate package. `Cargo.toml` leaves out the repository tests `c_release_workflow`, `gate_cobol_compiler`, `release_files`, `validation_report_coverage`, `workflow_uses`, `xll_coverage`, `tests/bibliography` and `tests/c-archives`; they still run in `tools/gate.sh` and in the workspace tests of the platforms (not in the unpacked package).
- Python: `mypy --strict` passes (typed `_SIGNATURES`). Gate: a missing `mypy` fails the gate and names mypy; it no longer skips the step.

- Add `tools/check_language_functions.py` and `docs/language-coverage.md`: the gate fails when a language folder lacks a function of the C header.
- Gate: when gnatcheck fails, the Ada step prints each finding (file, line, column and rule text) from `gnatcheck.out`, or the gnatcheck output and the path it looked for. The step deletes the old `gnatcheck.out` first.
- Add the register of sources and methods: `docs/bibliography/`, `docs/methods/`, `tools/bibliography.py` (`--check` in the gate, `--write`), `tests/bibliography/`. All 24 public functions have an entry and a method section; 7 are complete and 17 are in `docs/missing-citations.txt` because nobody read the cited source. Only doc comments change in `src/`. AGENTS.md has the owner decision of 2026-12-25 about sources.

- Add `COMBINATORICS.PERMUTATION_RANK` and `COMBINATORICS.PERMUTATION_UNRANK` to `excel-xll/`, with a replay and error tests.
- Gate: the COBOL steps use the `cobc` whose version was checked (no `/usr/bin` PATH override). The version check requires GnuCOBOL 3.2 or later. A failed replay prints the last lines of its output.
- Add `cobol/`: copybooks and `CALL` of all 24 C functions for GnuCOBOL 3 or later.
  Replay the fixtures. Check errors and the complete example. Add the user page.
- The C release adds archives for Windows ARM64 and for x86-64-v3 and x86-64-v4 (Linux and Windows); the normal archives stay baseline.

- Add `spec/*.yaml`, one spec file for each public function (or group of forms), `tools/check_specs.py`, `examples/validation_report.rs` and `docs/validation-report.json`. The gate checks the specs and makes the validation report again.

- Add `platform-wheels.yml` and `platform-tests.yml` to `.github/workflows/`. `wheels.yml` and `release-ci.yml` call these files, not files of another repository.

- Publish the Python package to PyPI from the tag `py-v*`, and set the version 0.1.0 in every package.

## 0.1.0 - 2026-12-24

- Add the release files: the workflows `release.yml`, `npm.yml` and `cpan.yml` (a tag publishes, a manual start is a dry run),
  the licence files and the changelog in `go/`, the Go module path `ricemath.com/combinatorics`, and `docs/release-first.md`.
- Add the NuGet package `RiceMath.Combinatorics` with the C library for each built platform, and the workflow `nuget.yml`.
  The gate packs it and replays the C# tests from the package.
- Build and test the NuGet package with `csharp/pack.sh` and the workflow `nuget.yml`: the package is built from the C library of five platforms and its fixture replay runs on each. Nothing is published.
- Add `csharp/`: all 24 C functions as the .NET assembly `RiceMath.Combinatorics` (`net10.0`, `LibraryImport`).
  Replay exact fixtures. Check errors, four threads, strict build and format. Add the user page.
- Add the workflow `c-release.yml`: prebuilt C library archives for Linux, macOS and Windows, published on a version tag.
- Add `fortran/`: ISO C interfaces for all 24 C functions.
  Replay the fixtures. Check errors and the complete example with fpm.

- Add `java/`: all 24 C functions through the Java 22 Foreign Function and Memory API.
  Replay exact fixtures. Check errors, four threads, strict compile and API docs.
- Add `python/`: the typed `pyrmathcombinatorics` package over the C library.
  Bundle the library in a wheel. Replay fixtures, examples, errors and four threads offline.
  Declare public exports. Share Gray code calls and partition iterator logic.

- Add `wasm/`: a WebAssembly module and the ES module `@ricemath/combinatorics` with types.
  The gate builds the module and replays the fixtures under Node.

- Add the C library in `capi/` with all 24 exports and a generated header.
  Check fixtures, errors, four threads, a C99 smoke test and the documented example.

- Add `necklace::{least_rotation, next_necklace, necklace_count, bracelet_count}`.
  Use linear rotation search and exact Burnside counts.
- Add `tree::{prufer_encode, prufer_decode}`.
  Check trees, code entries and caller buffers before output writes.

- Add `partition::{set_partition_rank, set_partition_unrank, next_set_partition, next_integer_partition}`.
  Check growth strings, active parts and buffer lengths before writes.

- Add the `combination` and `gray` modules: subset rank, unrank, next, and the Gray code.

- Add `arithmetic::{inverse, compose, inversions, is_even, cycle_type, order}`.
  Check inputs and order overflow. Use caller-owned output buffers.

- Seed: `permutation::{rank, unrank, next_permutation}`, the error type, the fixtures and the gate.
