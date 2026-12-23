Plan: write excel/examples/example.ts, docs/excel.md, excel/tests/docs.test.ts, one README bullet.
The test runs the example over the wasm module and compares with the doc block after the marker.
No bound function is missing in this wrapper (all 24 ids exist in functions.json); the unbound list is empty.
- 12:45 read excel/src, functions.json, gate step; starting to write files.
- Wrote all files. The example ran by hand over the built wasm and its output is in the doc. prettier --check on excel passed.
- eslint, docs.test.ts and tools/gate.sh runs were refused (permission), so they were not run here. Added the two new files to excel/eslint.config.mjs.
