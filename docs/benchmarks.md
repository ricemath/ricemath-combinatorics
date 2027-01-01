# Batch calls and SIMD

## Choice

No functions are selected for double-precision row batches.
The public API uses exact integers and combinatorial arrays.
It has no plain `f64` function to use as a batch definition.
The number forms index, `docs/number-forms.tsv`, records this for each function.
The public exports are in `src/lib.rs`.

The task permits no batch calls for a library of whole numbers or whole-array
algorithms. Thus this change adds no Rust, C or Python batch calls.
There are no new function gaps in the other language bindings.

## SIMD decisions

Here, a SIMD candidate has a fixed sequence of real add, subtract, multiply,
divide and square root operations, or a sum over an array.
The following decisions apply to that row-batch scope.
They do not rule out separate work on integer SIMD.

| Function | SIMD candidate | Reason |
|---|---|---|
| `inverse` | No | Validates an integer permutation and writes to indexed output positions. |
| `compose` | No | Validates integer permutations and uses indexed lookups. |
| `inversions` | No | Compares pairs of integer items and counts their order. |
| `is_even` | No | Counts integer permutation cycles to return parity. |
| `cycle_type` | No | Follows permutation cycles and orders their integer lengths. |
| `order` | No | Combines integer cycle lengths with checked least common multiples. |
| `combination_rank` | No | Validates a subset and adds exact integer counts in input-dependent loops. |
| `combination_unrank` | No | Uses exact counts and rank-dependent branches to construct a subset. |
| `next_combination` | No | Finds the next integer subset through comparisons and updates. |
| `gray_encode` | No | Uses integer shifts and exclusive-or. |
| `gray_decode` | No | Uses integer shifts and exclusive-or. |
| `least_rotation` | No | Compares array items to find the least cyclic order. |
| `next_necklace` | No | Updates integer symbols with input-dependent carry and period tests. |
| `necklace_count` | No | Uses exact integer powers and divisor counts. |
| `bracelet_count` | No | Uses exact integer powers and divisor counts with reflection terms. |
| `set_partition_rank` | No | Validates a restricted growth string and adds exact integer counts. |
| `set_partition_unrank` | No | Uses exact counts and rank-dependent branches to construct a growth string. |
| `next_set_partition` | No | Finds and updates the next integer growth string. |
| `next_integer_partition` | No | Redistributes integer parts with input-dependent loops. |
| `rank` | No | Ranks an integer permutation with comparisons and checked integer arithmetic. |
| `unrank` | No | Selects permutation items from an exact integer rank. |
| `next_permutation` | No | Compares and rearranges array items. |
| `prufer_encode` | No | Validates integer tree edges and selects leaves. |
| `prufer_decode` | No | Uses integer degrees and leaf selection to construct tree edges. |

No SIMD kernel is added. No timings or speed claims are reported.
This task did not measure performance.
