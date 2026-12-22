# PLAN: ricemath-combinatorics

Status: seeded. The seed holds the error type, `permutation::{rank, unrank, next_permutation}`, the fixtures of every planned function and
the gate. The other functions come row by row. Nothing is published (`publish = false`).

Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. no_std, no allocation, exact integers.

## Functions

- `permutation`: rank, unrank, next_permutation (seed)
- `arithmetic`: inverse(p, out), compose(p, q, out) with out[i] = p[q[i]], inversions(p) -> u64, is_even(p), cycle_type(p, out) -> usize (lengths, largest first), order(p) -> u128
- `combination`: combination_rank(n, items) -> u128, combination_unrank(n, rank, out), next_combination(n, items) -> bool (items rise; lexicographic order)
- `gray`: gray_encode(u64) -> u64, gray_decode(u64) -> u64
- `partition`: set_partition_rank(growth) -> u128, set_partition_unrank(rank, out), next_set_partition(growth) -> bool (restricted growth strings), next_integer_partition(parts, len) -> Option<usize> (from n down to 1 + 1 + ...)
- `necklace`: least_rotation(items) -> usize, next_necklace(k, items) -> bool, necklace_count(n, k) -> u128, bracelet_count(n, k) -> u128
- `tree`: prufer_encode(n, edges, work, out), prufer_decode(code, work, out)

Signatures are the short form: a function that can fail gives `Result<_, Error>`, `out` and `work` or
`scratch` are slices of the caller, and a float function is generic over the sealed trait `Float`.

## Limits of the scope

Counting numbers (Bell, Stirling, Catalan, binomial tables) are in `ricemath-sequences`. Permutation groups, Young tableaux and random objects are out.

## Design

- `no_std` with no allocation: the caller gives each buffer. No `unsafe`. Dependency: none.
- An error names the argument and the rule. A function that returns an error leaves `out` unchanged where
  that costs nothing, and its doc comment says so.
- No function panics for any input. Integer results that do not fit give `Error::Overflow`.

## Fixtures

`tests/fixtures/values.tsv` has the columns function, args, error, value, scale. Arguments have a semicolon
between them, list items a comma, and lists of lists a vertical bar. The generator lists every object with Python `itertools` and takes its place in the sorted list. It uses no ranking formula.

## Rows

1. `COMBINATORICS-ARITHMETIC`: permutation arithmetic: inverse, product, parity, cycle type and order
2. `COMBINATORICS-COMBINATIONS-AND-GRAY`: rank, unrank and next of k-subsets, and the binary Gray code
3. `COMBINATORICS-PARTITIONS`: set partitions as restricted growth strings, and integer partitions
4. `COMBINATORICS-NECKLACES-AND-TREES`: necklaces, bracelets, the least rotation and Pruefer codes
5. The C library in `capi/`, then the wasm package in `wasm/`, then the Python package in `python/`.
