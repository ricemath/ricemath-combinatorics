I inspected the declared base and found the number-form tool already present with the callback-safe regex.
The retained finding is the Ruff FBT001 positional boolean argument, plus a stale Ruff baseline report.
I will inspect the baseline checker’s expected update path and align the check signature with the lint standard.
I will run focused checks only because this run explicitly forbids the whole gate.
The tool now uses a keyword-only complete flag, which clears Ruff FBT001 without suppressions.
The focused Ruff check, number-form --check, and lint standard checker pass.
The old baseline finding is resolved because its exact Ruff diagnostic set now matches.
Next I will run formatting and focused Rust lint/test checks that apply to the touched script, then inspect the final diff.
