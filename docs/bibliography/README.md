# Bibliography register

Every public function shows its sources and its method. A statement must be true, so a gap stays visible until it is closed.

## Files

- `works.toml`: one table for each work, `[brent1973]` (first author and year). Keys: `kind` (paper, book, standard, report, dataset, web, code), `authors` (list), `title`, `year`; when they exist `container`, `volume`, `issue`, `pages`, `publisher`, `edition`, `doi`, `url`; `checked` = where the data were checked and the date, or `"no"`.
- `functions.toml`: one table for each public function, `["name"]` or `["Type::method"]`; `["Type::*"]` covers the plain accessors of a type. Keys: `kind`; `method` = `"docs/methods/<module>.md#<heading>"`; `refs` = list of `{work, locator, read, via, role}`; `note`.
  - `read` is `direct`, `via` (then `via` is the key of the work that was read) or `none`.
  - `role` is `formula`, `algorithm`, `constants`, `range` or `see-also`.
  - `kind` is `published`, `textbook`, `derived`, `definition`, `algorithm`, `constants` or `same-as` (a bulk, `_u`, `_into` or typed form; `of` = the plain function; no refs).
- `docs/methods/<module>.md`: a section for each function that is not same-as. It says what the function calculates, the equation, the steps that the code really does, the valid range and errors, and the derivation or the source. A `definition` section has a paragraph that starts `**Definition.**`; a `derived` section has one that starts `**Derivation.**`.
- `docs/missing-citations.txt`: `name<TAB>reason`, one line for each function that is not complete.
- `first-gaps.txt`: the names that were gaps at the start. It only gets shorter.
- Written by the tool: `works.bib`, `docs/pages/bibliography.md`, the `# References` part of each rustdoc, a Sources line for each function in `docs/pages/functions.md`, and one line in `README.md`.

## Complete

A function is complete when it is: `definition` or `derived`, with the definition or a full derivation from stated starting equations in its section; or another kind with one ref that has a locator and `read` direct or via; or same-as a complete function. Fitted coefficients cannot be derived.
A work that nobody read has `read = "none"` and `locator = "missing"`.
A spec citation of a publication gets `work: <key>`; its `read` may not say more than the register.

## Commands

- `python3 -I tools/bibliography.py --write` makes the written files.
- `python3 -I tools/bibliography.py --check` fails, with the name and what to write, when an entry or a section is missing, a complete function is in the gap list, a gap is not in `first-gaps.txt`, a name is not in `src/`, a ref names no work, `via` or a heading is missing, a direct or via ref has no locator, or a written file differs.
- `python3 -I tests/bibliography/test_bibliography.py` proves each failure on a small sample.

The formula of a work is published in that work. A paper does not make a work public domain.
