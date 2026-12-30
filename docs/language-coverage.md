# Language coverage

Each language folder has each function of the C header `capi/include/ricemath_combinatorics.h`.
`tools/check_language_functions.py` checks this in the gate. It reads the source of each folder.
A function that a language does not have needs a row in the table below, with the technical reason.
The tool also compares the names of the header with the names of the compiled C library.

| language | function | reason |
|---|---|---|
| ada | permutation_rank | the name is Rank, in the permutation package |
| ada | permutation_unrank | the name is Unrank, in the permutation package |
