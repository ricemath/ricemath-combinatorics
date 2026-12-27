# Release 0.1 scope

The release implements the functions in [PLAN.md](../PLAN.md#functions).
The names below are outside release 0.1. This list does not promise a later release.

## Upstream names outside this release

This list records the scope gaps named in
[the verification criteria, D1.13](sverif/dod.md#table-of-statements).
That review names SymPy as an interface reference. It says the upstream names
are unverified because no upstream source was available. This list keeps that
limit. It does not claim a complete inventory of the upstream API.

| Name used in the review | Release 0.1 limit |
|---|---|
| `random_bitstring` | Random objects are outside the plan. |
| `multiset_permutations` | No separate iterator for multiset permutations. Use `next_permutation` with a caller-owned list. |
| `kbins` | No bins interface. |
| `ordered_partitions` | No ordered-partition iterator. |
| `graycode_subsets` | No subset iterator in Gray-code order. The API encodes and decodes integer Gray codes. |
| Pruefer `prev` | No previous-code function. The API encodes and decodes trees. |
| Set-partition `prev` / previous-of-all | No previous-partition function. The API ranks, unranks and advances set partitions. |

Counting numbers (Bell, Stirling, Catalan and binomial tables) belong to
`ricemath-sequences`. Permutation groups, Young tableaux and random objects
are outside this crate. These limits come from
[PLAN.md](../PLAN.md#limits-of-the-scope).
