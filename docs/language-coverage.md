# Language coverage

Each language folder has each function of the C header `capi/include/ricemath_combinatorics.h`.
`tools/check_language_functions.py` checks this in the gate. It reads the source of each folder.
For `cobol/` only, the README also counts: a program calls the C function directly.

This table lists the exceptions. A function that is there must not be in the table.
"Not written yet" is not a reason. A language with no 32-bit number type (R, Excel) gets one line with
the function `*_f32`, not one line for each function.

| language | function | other name or reason |
|---|---|---|

Other names are in the table of name rules in the tool: Go and Ada call `permutation_rank` and
`permutation_unrank` `Rank` and `Unrank` in the permutation module, and R calls `order` `permutation_order`.
