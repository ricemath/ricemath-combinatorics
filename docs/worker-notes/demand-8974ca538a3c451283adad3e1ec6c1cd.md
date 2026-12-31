I will remove correctable lint exceptions in whole files from the top of the baseline.
I will keep public names, signatures, and result bits unchanged.
I will update my baseline part and run formatting, Clippy, focused tests, and lint checks.
The launcher runs the full gate; this session will not run it.
The baseline has 22 exceptions in three files. Removing XLL suppressions reproduced 18 macro-parentheses errors. A private pointer typedef now keeps the same signatures without the misleading multiplication syntax. The first mw-test invocation selected zero tests; I will use test target names.
