Read the project plan and source rules.
Fix the reported Python test typing errors with a small change.
Reuse the existing package functions and keep fixtures unchanged.
Run the focused Python checks and the project gate.
Reproduced all ten Pyright errors. Replaced mixed function and argument pairs with typed calls. Kept all cases and the existing Gray decode function. Fixed Ruff's type-only import rule. Next run the checks and gate.
Finished: Pyright reports zero errors and Ruff passes. All six wheel tests pass in under one second. The project gate exits 0 and ends with GATE GREEN. Mypy is not installed. No fixture or package function changed.
