I will remove correctable lint exceptions in whole files from the top of the baseline.
I will keep public names, signatures, and result bits unchanged.
I will update my baseline part and run formatting, Clippy, focused tests, and lint checks.
The launcher runs the full gate; this session will not run it.
The baseline has 22 exceptions in three files. Removing XLL suppressions reproduced 18 macro-parentheses errors. A private pointer typedef now keeps the same signatures without the misleading multiplication syntax. The first mw-test invocation selected zero tests; I will use test target names.
All 22 baseline exceptions are removed. The report now propagates fixture parsing errors, and the harness includes private headers instead of C translation units. Clippy passes, and check_lints.py reports zero baseline exceptions. I am checking report byte equality and XLL behavior next.
Clang-tidy and cppcheck pass for both XLL files after the fixes. The report output matches the saved output exactly. The new reader edge tests exposed two assertion-style Clippy errors; those assertions are corrected. The XLL cross build and Wine harness are in progress.
Formatting and Clippy pass after the new test assertions were fixed. The C link first failed because the fallback native library list omitted synchronization; rustc reports the exact libraries, which I now use. Several mw-test selector forms collected zero tests; I am checking its command form before using direct focused Cargo targets.
