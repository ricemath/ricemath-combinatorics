# Provenance

The code is written new from the mathematics. No upstream code is ported.

## Methods

sympy (BSD-3-Clause) `utilities/iterables.py`, `combinatorics/graycode.py` and `prufer.py`: documentation only. Textbooks and papers as recalled (`read: none`): Knuth, The Art of Computer Programming volume 4A; Booth 1980; Fredricksen, Kessler and Maiorana.

`read: none` means that no text of the source was read for the seed.

## Interface references

| Source | Licence | Use |
|---|---|---|
| Microsoft Excel C API reference (public documentation on Microsoft Learn) | documentation | Microsoft Excel C API reference (public documentation on Microsoft Learn): used for interoperability facts only (XLOPER12 type layout, xltype* and xlf*/xlc* constants, Excel12/Excel12v and xlAutoOpen/xlAutoClose/xlAutoFree12 signatures, calling convention). No documentation text, SDK header (xlcall.h) or sample code is copied; the Excel XLL SDK files are not used. Owner-approved 2026-12-04. |

## Not permitted

The Rust crate `math-prime-util` and Perl modules under the Perl licence: do not read or copy them.

## Tools

| Tool | Licence | Use |
|---|---|---|
| Python standard library | PSF-2.0 | the fixture generator and the gate checks |

## Workflow template

| Source | Commit | Licence | Use |
|---|---|---|---|
| ricemath-roots `.github/workflows/c-release.yml` | 15fc77b485c44db343662499f8178473234f911f | MIT OR Apache-2.0 | copied with the library names changed: `.github/workflows/c-release.yml` |
| https://raw.githubusercontent.com/ricemath/ricemath-roots/15fc77b485c44db343662499f8178473234f911f/docs/ci-template.md | 2026-12-23 | fd27fba2d1f377fa133f9e04ce338f3efc3375f7e29fa2ee2d6e354e838ae625 | docs/sources/ci-template/ci-template.md |
