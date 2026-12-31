I will inspect the shared number crate and this library's error and export types.
I will add the exact-number input module and connect it to the crate API.
I will update only task-approved dependency, changelog, and joined-part files.
I will run focused Rust checks, then the required gate if time permits.
- 2026-12-31T07:13:24Z launcher: no commit for 60 s; 90 s elapsed. Files changed so far: CHANGELOG.d/lint-script-excel-gate.md, CHANGELOG.d/lint-script-for-each-language.md, docs/worker-notes/demand-56c18c8f1eea4341bdc38cea3f41bb46.md, tests/lint_script.rs, tools/gate.d/90-lint.sh, tools/gate.sh, tools/lint.sh.
- 2026-12-31T07:15:56Z launcher: no commit for 60 s; 242 s elapsed. Files changed so far: AGENTS.md, CHANGELOG.d/lint-script-excel-gate.md, CHANGELOG.d/lint-script-for-each-language.md, CHANGELOG.d/number-types.md, Cargo.lock, Cargo.toml, NOTICE, docs/worker-notes/demand-56c18c8f1eea4341bdc38cea3f41bb46.md, go/NOTICE, src/lib.rs, src/number.rs, tests/lint_script.rs.
- 2026-12-31T07:16:57Z launcher: no commit for 60 s; 303 s elapsed. Files changed so far: AGENTS.md, CHANGELOG.d/lint-script-excel-gate.md, CHANGELOG.d/lint-script-for-each-language.md, CHANGELOG.d/number-types.md, Cargo.lock, Cargo.toml, NOTICE, docs/worker-notes/demand-56c18c8f1eea4341bdc38cea3f41bb46.md, go/NOTICE, src/lib.rs, src/number.rs, tests/lint_script.rs.
- 2026-12-31T07:17:58Z launcher: no commit for 60 s; 364 s elapsed. Files changed so far: AGENTS.md, CHANGELOG.d/lint-script-excel-gate.md, CHANGELOG.d/lint-script-for-each-language.md, CHANGELOG.d/number-types.md, Cargo.lock, Cargo.toml, NOTICE, docs/worker-notes/demand-56c18c8f1eea4341bdc38cea3f41bb46.md, go/NOTICE, src/lib.rs, src/number.rs, tests/lint_script.rs.
The focused number tests, clippy, lint checker, and docs build pass.
The full gate passes through language package checks, then lint_script tests fail because they call `git init` in temporary fixtures; sandbox blocks that operation.
The first gate run also hit read-only npm cache; rerun with `/tmp/npm-cache` passed wasm examples and proceeded further.
