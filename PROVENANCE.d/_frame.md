# Provenance

The code is written new from the mathematics. No upstream code is ported.

## Methods

sympy (BSD-3-Clause) `utilities/iterables.py`, `combinatorics/graycode.py` and `prufer.py`: documentation only. Textbooks and papers as recalled (`read: none`): Knuth, The Art of Computer Programming volume 4A; Booth 1980; Fredricksen, Kessler and Maiorana.

`read: none` means that no text of the source was read for the seed.

## Interface references

| Source | Licence | Use |
|---|---|---|
| Microsoft Excel C API reference (public documentation on Microsoft Learn) | documentation | Microsoft Excel C API reference (public documentation on Microsoft Learn): used for interoperability facts only (XLOPER12 type layout, xltype* and xlf*/xlc* constants, Excel12/Excel12v and xlAutoOpen/xlAutoClose/xlAutoFree12 signatures, calling convention). No documentation text, SDK header (xlcall.h) or sample code is copied; the Excel XLL SDK files are not used. Owner-approved 2026-12-04. |
<!-- parts -->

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
| https://raw.githubusercontent.com/sympy/sympy/master/LICENSE | 2026-12-27 | 7dd70629ccb62e03d679f6be35822c37bd34840ee841554a87d54b5af51443b5 | docs/sources/sympy/LICENSE |
| https://raw.githubusercontent.com/sympy/sympy/master/sympy/utilities/iterables.py | 2026-12-27 | 17abcd54967a8ac5253ad6e4f8c5d002f6957f633f755a54eea93ac6b22ebcc0 | docs/sources/sympy/iterables.py |
| https://raw.githubusercontent.com/sympy/sympy/master/sympy/combinatorics/graycode.py | 2026-12-27 | 8a5bb97d57c576e42a10ea5986ab43684c5d2f1dee90dda37fcb60536abc90f2 | docs/sources/sympy/graycode.py |
| https://raw.githubusercontent.com/sympy/sympy/master/sympy/combinatorics/prufer.py | 2026-12-27 | ee4d18e16bbdf2931bc1c06750412f25625be5b3ccd154d36d03bcc441e467b1 | docs/sources/sympy/prufer.py |
