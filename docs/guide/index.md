# Guides

Each guide answers one task. It has a complete Rust example that the gate runs, the same call in Python, a table of inputs, the errors and the pitfalls.

- [Rank and unrank a permutation](rank-and-unrank-a-permutation.md): To turn an ordering of the items `0..n` into one number, call `rank`.
- [List every ordering of items](list-every-ordering-of-items.md): To visit each ordering of a list, one after the other, start with the items in rising order and call `next_permutation` until it answers `false`.
- [Number the subsets of a set](number-the-subsets-of-a-set.md): To pick `k` items from the set `0..n` and give the pick one number, call `combination_rank`.
- [Count rings of beads](count-rings-of-beads.md): To count the different rings of `n` beads in `k` colours, call `necklace_count` when you may only turn the ring.
- [Convert a number to a Gray code](convert-a-number-to-a-gray-code.md): To write a number so that its neighbour differs in one bit only, call `gray_encode`.
- [Store a labelled tree as a short code](store-a-tree-as-a-short-code.md): To store a labelled tree on `n` vertices as a list of `n - 2` numbers, call `prufer_encode`.

The [function guide](../pages/functions.md) lists every function. The [examples page](../pages/examples.md) has more examples.

## Which function do I need?

- **How do I number an arrangement, or pick the n-th one?** Use `rank` and `unrank`: [rank and unrank a permutation](rank-and-unrank-a-permutation.md).
- **How do I loop over all arrangements, all orderings, or all permutations?** Use `next_permutation`: [list every ordering of items](list-every-ordering-of-items.md).
- **How do I pick k items from n, or number a lottery ticket (n choose k)?** Use `combination_rank` and `combination_unrank`: [number the subsets of a set](number-the-subsets-of-a-set.md).
- **How many different necklaces, bracelets or rings of beads exist?** Use `necklace_count` or `bracelet_count`: [count rings of beads](count-rings-of-beads.md).
- **How do I make a code in which neighbours differ in one bit (reflected binary code)?** Use `gray_encode` and `gray_decode`: [convert a number to a Gray code](convert-a-number-to-a-gray-code.md).
- **How do I store a tree as a list of numbers (Pruefer sequence)?** Use `prufer_encode` and `prufer_decode`: [store a labelled tree as a short code](store-a-tree-as-a-short-code.md).
- **Other questions** (parity, cycles, set partitions, integer partitions): see the [function guide](../pages/functions.md).
