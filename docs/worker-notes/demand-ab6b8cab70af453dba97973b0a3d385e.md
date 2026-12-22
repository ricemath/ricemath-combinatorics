Read PLAN.md and the repository source rules.
Will add Python bindings over the C library, with owned buffers and typed values.
Will begin with failing coverage and fixture tests, then run the project gate.
Will keep the work offline and leave the task plan unchanged.
- 2026-12-22T21:00:24Z launcher: no commit for 60 s; 150 s elapsed. Files changed so far: docs/worker-notes/demand-ab6b8cab70af453dba97973b0a3d385e.md, python/tests/test_package.py.
The first API and fixture tests fail because the package is absent. Added all C bindings, typed value wrappers and five iterators; the first fixture run is in progress.
Fixture replay and four-thread replay pass. Replaced an incorrect overflow test with an overflowing necklace count. Added the offline wheel builder and user guide; checking strict lint before gate integration.
All five Python tests pass from an extracted wheel in isolated Python, including the four-thread replay. Wheel records, licences and metadata pass. The gate now bundles the release C library and runs Python checks without network installs.
The first full gate is running. Added explicit dimensionless units to each function docstring and checked empty objects, iterator independence and per-thread error details. Mypy is not installed; Ruff passes.
Complete: the final tools/gate.sh run exits 0 and ends with GATE GREEN. All five Python tests and Ruff pass from the bundled wheel. Mypy is unavailable and is skipped. No fixture or task-plan changes were made.
