# ricemath-combinatorics

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

Each language folder has each function of the C header. The exceptions are in [language-coverage](../language-coverage.md); there are none now.

## In plain words

This library numbers, lists and counts small collections of objects, such as orderings, subsets, ways to split a set, rings of beads and trees. It uses exact whole numbers and never allocates memory, so it also runs in tiny programs (the crate is <abbr title="Rust code that does not need the standard library, so it can run on small devices">no_std</abbr>).

**What you can do with it:**

- Turn an ordering of `0..n` into one number, and back: [rank](#rank) and [unrank](#unrank).
- Visit every ordering, one after the other: [next_permutation](#next_permutation).
- Combine, undo and describe orderings: [compose](#compose), [inverse](#inverse), [cycle_type](#cycle_type), [order](#order).
- Count how far an ordering is from sorted, or tell if it is even or odd: [inversions](#inversions), [is_even](#is_even).
- Number and list the subsets of a given size: [combination_rank](#combination_rank), [combination_unrank](#combination_unrank), [next_combination](#next_combination).
- Count and list the ways to split a set into groups, or to write a number as a sum: [set_partition_rank](#set_partition_rank), [next_set_partition](#next_set_partition), [next_integer_partition](#next_integer_partition).
- Count and list rings of coloured beads: [necklace_count](#necklace_count), [bracelet_count](#bracelet_count), [next_necklace](#next_necklace).
- Convert between numbers and Gray codes, or between trees and short codes: [gray_encode](#gray_encode), [gray_decode](#gray_decode), [prufer_encode](#prufer_encode), [prufer_decode](#prufer_decode).

**Who uses it:**

- Test engineers, who run a program on every ordering or every subset of its inputs, one at a time.
- Electronics engineers, who use a Gray code on a rotary encoder so that a reading is wrong by at most one step.
- Chemists, who count how many different rings a molecule can form when its atoms or groups have several kinds.
- Graph and network researchers, who store a labelled tree as a short list of numbers or count all such trees.
- Data analysts, who list every way to group a small set of items.

**Main topics:**

- [Permutations](https://en.wikipedia.org/wiki/Permutation): the different orderings of the numbers `0` to `n-1`.
- [Lexicographic order](https://en.wikipedia.org/wiki/Lexicographic_order): the dictionary order that numbers every object in a list.
- [Combinations](https://en.wikipedia.org/wiki/Combination): the subsets of a fixed size.
- [Gray codes](https://en.wikipedia.org/wiki/Gray_code): lists of numbers in which each neighbour changes in one bit.
- [Partitions of a set](https://en.wikipedia.org/wiki/Partition_of_a_set): the ways to split a set into groups.
- [Integer partitions](https://en.wikipedia.org/wiki/Partition_(number_theory)): the ways to write a whole number as a sum of smaller whole numbers.
- [Necklaces](https://en.wikipedia.org/wiki/Necklace_(combinatorics)) and bracelets: rings of symbols that you may turn, and for a bracelet also flip.
- [Pruefer codes](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence): a short list of numbers that stands for a labelled tree.

**A small example:** the permutation `[2, 0, 1]` is number 4 in dictionary order, counted from 0.

Number types: `name` takes `f64`. `name_f32` takes `f32` and rounds once. `name_u` takes measured numbers. `name_ratio` takes integers and exact ratios. A ratio result stays exact when its formula uses only whole powers and `+`, `-`, `*` or `/`, and the result fits. An integer that `f64` cannot hold, such as `9_007_199_254_740_993_i64`, is an error. For example, `4.0_f64` is an `f64`, `4.0_f32` is an `f32`, a measured value can carry `4.0` with its uncertainty, and `Fraction::from_int(4)` is exact. See `docs/number-forms.tsv` for the list.

```rust
use ricemath_combinatorics::permutation::{next_permutation, rank};
assert_eq!(rank(&[2, 0, 1]), Ok(4));
let mut items = [1, 1, 2];
assert!(next_permutation(&mut items));
assert_eq!(items, [1, 2, 1]);
```

![The permutations of 0, 1, 2 and the 2-item subsets of 0..4 in dictionary order, with their ranks](../images/lex-rank.svg)

## Words to know

- **[Permutation](https://en.wikipedia.org/wiki/Permutation):** an ordering of the numbers `0` to `n-1`, each used one time. `[2, 0, 1]` is a permutation.
- **[Subset](https://en.wikipedia.org/wiki/Subset), [combination](https://en.wikipedia.org/wiki/Combination):** some items chosen from `0..n`, where the order does not matter. The library writes them in rising order.
- **[Lexicographic order](https://en.wikipedia.org/wiki/Lexicographic_order):** the order of words in a dictionary. Compare the first item, then the second, and so on.
- **Rank:** the place of an object in that order, counted from 0. **Unrank** is the reverse: it builds the object from its place.
- **[Binomial coefficient](https://en.wikipedia.org/wiki/Binomial_coefficient):** `C(n, k)`, the number of subsets of `k` items in a set of `n` items.
- **[Cycle](https://en.wikipedia.org/wiki/Cyclic_permutation):** items that a permutation moves around in a loop. A cycle of length 1 is a fixed point.
- **[Inversion](https://en.wikipedia.org/wiki/Inversion_(discrete_mathematics)):** a pair of items in the wrong order.
- **[Parity](https://en.wikipedia.org/wiki/Parity_of_a_permutation):** whether a permutation is even or odd.
- **[Gray code](https://en.wikipedia.org/wiki/Gray_code):** a way to write numbers in binary so that neighbours differ in one bit. A <abbr title="the smallest piece of data: 0 or 1">bit</abbr> is one binary digit.
- **[Partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set):** a split of a set into groups, where each item is in exactly one group.
- **<abbr title="a list that gives each item the number of its group: the first item is 0 and each next item is at most one more than the largest so far">Restricted growth string</abbr>:** the way this library writes a partition of a set.
- **[Bell number](https://en.wikipedia.org/wiki/Bell_number):** the number of partitions of a set of `n` items.
- **[Integer partition](https://en.wikipedia.org/wiki/Partition_(number_theory)):** a way to write `n` as a sum of positive whole numbers, where the order does not matter.
- **[Necklace](https://en.wikipedia.org/wiki/Necklace_(combinatorics)):** a ring of symbols. Turning the ring does not make a new necklace. A bracelet is a necklace that you may also flip.
- **[Burnside's lemma](https://en.wikipedia.org/wiki/Burnside%27s_lemma):** a rule that counts objects up to a symmetry by averaging over the symmetries.
- **[Labelled tree](https://en.wikipedia.org/wiki/Tree_(graph_theory)):** a connected graph with no loop, where each [vertex](https://en.wikipedia.org/wiki/Vertex_(graph_theory)) has its own number. A leaf is a vertex with one edge.
- **[Pruefer code](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence):** a list of `n-2` numbers that stands for a labelled tree with `n` vertices.
- **<abbr title="a part of an array, given as a start and a length">Slice</abbr> and <abbr title="memory that the caller owns and the function fills">buffer</abbr>:** how you pass lists to the functions and how they give lists back.
- **`u128`:** a whole number type with 128 bits, up to about 3.4 x 10^38. When a result is larger, the function returns an `Overflow` error.

## How the parts fit together

- **Number and list objects.** Most kinds of object have the same three functions:
  - `rank`: object to number.
  - `unrank`: number to object.
  - `next`: object to the following object.
  - Use `next` to walk through all objects. Use `rank` and `unrank` to jump to one object or to store it as a number.
- **Permutations** ([rank](#rank), [unrank](#unrank), [next_permutation](#next_permutation)) number orderings. **Permutation arithmetic** ([compose](#compose), [inverse](#inverse), [inversions](#inversions), [is_even](#is_even), [cycle_type](#cycle_type), [order](#order)) works on one permutation after you have it. Usual order: build or read a permutation, call [cycle_type](#cycle_type), then [order](#order) or [is_even](#is_even).
- **Subsets** ([combination_rank](#combination_rank), [combination_unrank](#combination_unrank), [next_combination](#next_combination)) do for subsets what the first group does for orderings.
- **Set partitions** (`set_partition_*`, [next_set_partition](#next_set_partition)) number the splits of a set. [next_integer_partition](#next_integer_partition) splits a number instead of a set.
- **Necklaces** feed each other: [least_rotation](#least_rotation) gives the standard form, [next_necklace](#next_necklace) lists the necklaces from that form, and [necklace_count](#necklace_count) or [bracelet_count](#bracelet_count) say how many there are. Use [bracelet_count](#bracelet_count) when you may flip the ring.
- **Gray codes** ([gray_encode](#gray_encode), [gray_decode](#gray_decode)) stand alone. They work on one number at a time.
- **Trees** ([prufer_encode](#prufer_encode), [prufer_decode](#prufer_decode)) are inverse to each other.
- **Counts of objects** such as Bell or binomial tables are not here. They are in `ricemath-sequences`.

![A cycle of length 3 and a cycle of length 2 for the permutation 1, 2, 0, 4, 3](../images/cycles-order.svg)

## Permutations

Orderings of `0..n`: rank, unrank and the next ordering. The constant `permutation::MAX_LEN` is 34, because 34! is less than 2^128.

### rank

**In plain words:** Gives the position of a permutation in the dictionary order of all permutations. Use it to turn an arrangement of `0..n` into one number.

**Inputs:** `permutation`, a slice of `usize`. It must hold each of `0..n` one time, with `n` at most 34.

**Result:** The rank as a `u128`, counted from 0. `rank(&[2, 0, 1])` is 4.

**It fails when:** The slice is not a permutation of `0..n`, or `n` is above 34. The error is `InvalidInput` for `permutation`.

**Method:** It counts, for each item, how many smaller unused items remain, and combines these counts with factorial weights.

**More detail:** The six permutations of `0, 1, 2` in dictionary order are `012`, `021`, `102`, `120`, `201`, `210`. So `201` has rank 4. At each position, the code counts the smaller items that are not yet used. This gives one digit. The digits form a number in the [factorial number system](https://en.wikipedia.org/wiki/Factorial_number_system), also called the [Lehmer code](https://en.wikipedia.org/wiki/Lehmer_code). The limit of 34 items keeps `n!` inside a `u128`.

**How it fits:** [unrank](#unrank) is the inverse. [next_permutation](#next_permutation) steps through the same order. For the same idea on subsets, see [combination_rank](#combination_rank).

**Sources:** Lehmer code (web, n.d.), Factorial number system (web, n.d.). Method: `docs/methods/permutation.md#rank`. Status: not complete.

### unrank

**In plain words:** Builds the permutation of `0..n` that sits at a given position in dictionary order. Use it to pick or to number permutations.

**Inputs:** `rank`, a `u128` below `n!`. `out`, a slice of `usize` whose length `n` is at most 34. The function fills all of `out`.

**Result:** `out` holds the permutation. `unrank(4, &mut out)` with a length of 3 gives `[2, 0, 1]`.

**It fails when:** `out` is longer than 34 (`InvalidInput` for `out`), or `rank` is not less than the number of permutations (`InvalidInput` for `rank`). `out` is then unchanged.

**Method:** It divides the rank by factorials, one position at a time, and picks the matching unused item.

**More detail:** Think of the permutations as a list in dictionary order. The first item splits the list into `n` equal blocks of `(n-1)!` permutations. The quotient of the rank by the block size tells which item comes first. The remainder carries on to the next position. This is the reverse of the [factorial number system](https://en.wikipedia.org/wiki/Factorial_number_system) step in [rank](#rank).

**How it fits:** It is the inverse of [rank](#rank). Use [next_permutation](#next_permutation) when you want every permutation and not one.

**Sources:** Factorial number system (web, n.d.). Method: `docs/methods/permutation.md#unrank`. Status: not complete.

### next_permutation

**In plain words:** Rearranges a slice into the next arrangement in dictionary order. Use it in a loop to visit every arrangement once.

**Inputs:** `items`, a mutable slice of any type that has an order (`Ord`). Equal items are allowed.

**Result:** `true` and the slice holds the next arrangement. `false` and the slice is sorted, when it was the last one.

**It fails when:** It never fails. The end of the list is the `false` answer.

**Method:** Find the last place where an item is smaller than its right neighbour, swap it with the next larger item to its right, and reverse the tail.

**More detail:** Start with a sorted slice and call the function until it returns `false`. You then see each arrangement exactly one time. With equal items, a repeated arrangement is skipped: `[1, 1, 2]` goes to `[1, 2, 1]`, and the list has three arrangements, not six. This is the standard method for [lexicographic generation of permutations](https://en.wikipedia.org/wiki/Permutation#Generation_in_lexicographic_order). Each call needs no memory beyond the slice.

**How it fits:** [rank](#rank) and [unrank](#unrank) number the same sequence of arrangements. For subsets, the matching function is [next_combination](#next_combination).

**Sources:** Permutation (web, n.d.). Method: `docs/methods/permutation.md#next_permutation`. Status: not complete.

## Permutation arithmetic

These functions work on a permutation of `0..p.len()` and write results to a buffer that you own. They check that the input is a permutation first.

### inverse

**In plain words:** Writes the permutation that undoes `p`. Use it to go back from where each item went to where it came from.

**Inputs:** `p`, a permutation of `0..p.len()` (the empty slice is valid). `out`, a mutable slice with at least `p.len()` items.

**Result:** `out[p[i]] = i`. `inverse(&[2, 0, 1], &mut out)` gives `[1, 2, 0]`. Items of `out` after `p.len()` do not change.

**It fails when:** `p` is not a permutation (`InvalidInput` for `p`), or `out` is too short (`Length` for `out`). `out` is then unchanged.

**Method:** For each position `i`, it writes `i` into the slot `p[i]`.

**More detail:** If `p` sends item `i` to place `p[i]`, the inverse sends place `p[i]` back to item `i`. Composing a permutation with its [inverse of a permutation](https://en.wikipedia.org/wiki/Permutation#Product_and_inverse) gives the identity `[0, 1, 2, ...]`. The inverse of the inverse is `p` again.

**How it fits:** Use [compose](#compose) to check that `compose(p, inverse(p))` is the identity. [order](#order) tells how many repeats of `p` also give the identity.

**Sources:** Permutation (web, n.d.). Method: `docs/methods/arithmetic.md#inverse`. Status: complete.

### compose

**In plain words:** Combines two permutations of the same length into one: apply `q`, then look up `p`. Use it to chain rearrangements.

**Inputs:** `p` and `q`, permutations of `0..n` with the same length. `out`, a mutable slice with at least `n` items.

**Result:** `out[i] = p[q[i]]`. `compose(&[2, 0, 1], &[1, 0, 2], &mut out)` gives `[0, 2, 1]`.

**It fails when:** `p` or `q` is not a permutation (`InvalidInput`), `q` has a different length than `p` (`Length` for `q`), or `out` is too short (`Length` for `out`). `out` is then unchanged.

**Method:** One pass: for each `i`, it reads `q[i]` and then `p[q[i]]`.

**More detail:** This is the product of two permutations as [function composition](https://en.wikipedia.org/wiki/Permutation#Product_and_inverse). The result is again a permutation. The order matters: `compose(p, q)` is usually not `compose(q, p)`.

**How it fits:** [inverse](#inverse) gives the permutation that cancels one of the two. [cycle_type](#cycle_type) and [order](#order) describe what happens when you compose a permutation with itself.

**Sources:** Permutation (web, n.d.). Method: `docs/methods/arithmetic.md#compose`. Status: complete.

### inversions

**In plain words:** Counts how many pairs of items are in the wrong order. Use it as a measure of how far a permutation is from sorted.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** The number of pairs `i < j` with `p[i] > p[j]`, as a `u64`. `inversions(&[2, 0, 1])` is 2. The empty input has 0.

**It fails when:** `p` is not a permutation (`InvalidInput`), or the count does not fit in `u64` (`Overflow`).

**Method:** It compares every pair of items and counts the pairs that are out of order.

**More detail:** A sorted list has 0 inversions. The reversed list has the most, `n(n-1)/2`. In `[2, 0, 1]` the pairs `(2, 0)` and `(2, 1)` are inversions, so the count is 2. See [inversion](https://en.wikipedia.org/wiki/Inversion_(discrete_mathematics)). The work grows with the square of the length.

**How it fits:** [is_even](#is_even) gives only the parity of this count, and it is cheaper. [rank](#rank) numbers the same permutation by dictionary order.

**Sources:** Inversion (discrete mathematics) (web, n.d.). Method: `docs/methods/arithmetic.md#inversions`. Status: complete.

### is_even

**In plain words:** Tells whether a permutation is even or odd. Use it when a rule depends on the sign of a permutation.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** `true` when the number of inversions is even. `is_even(&[1, 0, 2])` is `false`. The empty input is even.

**It fails when:** `p` is not a permutation (`InvalidInput` for `p`).

**Method:** It finds the cycles and checks the parity of the length minus the number of cycles.

**More detail:** A swap of two items is odd. Every permutation is a product of swaps, and the number of swaps is always even or always odd for one permutation. This is the [parity of a permutation](https://en.wikipedia.org/wiki/Parity_of_a_permutation). The result agrees with the parity of [inversions](#inversions), but there is no count to overflow.

**How it fits:** [cycle_type](#cycle_type) gives the cycles that this function counts. [inversions](#inversions) gives the full count.

**Sources:** Parity of a permutation (web, n.d.). Method: `docs/methods/arithmetic.md#is_even`. Status: not complete.

### cycle_type

**In plain words:** Lists the lengths of the cycles of a permutation, longest first. Use it to see the shape of a permutation.

**Inputs:** `p`, a permutation of `0..p.len()`. `out`, a mutable slice with at least as many items as `p` has cycles (`p.len()` is always enough).

**Result:** The number of cycles. The first that many items of `out` hold the lengths, largest first. `cycle_type(&[1, 0, 2], &mut out)` returns 2 and `out` is `[2, 1, 0]`. Fixed points have length 1.

**It fails when:** `p` is not a permutation (`InvalidInput` for `p`), or `out` is shorter than the number of cycles (`Length` for `out`). `out` is then unchanged.

**Method:** It follows each cycle from its smallest item, and sorts the lengths.

**More detail:** A permutation splits into separate loops. In `[1, 0, 2]`, items 0 and 1 swap and item 2 stays. That is one [cycle](https://en.wikipedia.org/wiki/Cyclic_permutation) of length 2 and one of length 1. The list of lengths is the [cycle type](https://en.wikipedia.org/wiki/Permutation#Cycle_type). Two permutations have the same cycle type when they have the same shape.

**How it fits:** [order](#order) takes the least common multiple of these lengths. [is_even](#is_even) uses their count.

**Sources:** Cyclic permutation (web, n.d.), Permutation (web, n.d.). Method: `docs/methods/arithmetic.md#cycle_type`. Status: complete.

### order

**In plain words:** Finds how many times you must repeat a permutation to get back the identity. Use it to find the period of a shuffle.

**Inputs:** `p`, a permutation of `0..p.len()`.

**Result:** The least common multiple of the cycle lengths, as a `u128`. `order(&[1, 2, 0, 4, 3])` is 6. The empty input has order 1.

**It fails when:** `p` is not a permutation (`InvalidInput` for `p`), or the order does not fit in `u128` (`Overflow`).

**Method:** It takes the least common multiple of the cycle lengths, with checked multiplication.

**More detail:** After `m` repeats, an item in a cycle of length `L` is back home when `m` is a multiple of `L`. All items are home when `m` is a multiple of every cycle length. The smallest such `m` is the [least common multiple](https://en.wikipedia.org/wiki/Least_common_multiple). It is the [order](https://en.wikipedia.org/wiki/Order_(group_theory)) of the permutation as a group element. The example has a cycle of length 3 and one of length 2, so the order is 6.

**How it fits:** [cycle_type](#cycle_type) shows the lengths that go into this number. [compose](#compose) is the operation that you repeat.

**Sources:** Order (group theory) (web, n.d.), Least common multiple (web, n.d.). Method: `docs/methods/arithmetic.md#order`. Status: complete.

## Subsets

Subsets of `0..n` with `k` items, written in rising order and sorted in dictionary order.

### combination_rank

**In plain words:** Gives the position of a subset in the dictionary order of all subsets of the same size. Use it to turn a subset of `0..n` into one number.

**Inputs:** `n`, the size of the set. `items`, a slice of `usize` in strictly rising order, each below `n`. Its length is `k`.

**Result:** The rank as a `u128`, counted from 0. `combination_rank(4, &[2, 3])` is 5.

**It fails when:** `items` does not rise strictly or an item is not below `n` (`InvalidInput` for `items`), or a binomial number does not fit in `u128` (`Overflow`).

**Method:** It counts the subsets that come after `items`, with binomial coefficients, and subtracts from the total.

**More detail:** The six 2-item subsets of `0..4` in dictionary order are `01`, `02`, `03`, `12`, `13`, `23`. So `23` has rank 5. The code finds the number of subsets that come after `items`, as a sum of [binomial coefficients](https://en.wikipedia.org/wiki/Binomial_coefficient), and subtracts it from `C(n, k) - 1`. This is the [combinatorial number system](https://en.wikipedia.org/wiki/Combinatorial_number_system).

**How it fits:** [combination_unrank](#combination_unrank) is the inverse. [next_combination](#next_combination) walks through the same order. [rank](#rank) does the same job for permutations.

**Sources:** Combinatorial number system (web, n.d.), Binomial coefficient (web, n.d.). Method: `docs/methods/combination.md#combination_rank`. Status: not complete.

### combination_unrank

**In plain words:** Builds the subset of `0..n` that sits at a given position in dictionary order. The size of the subset is the length of `out`.

**Inputs:** `n`, the size of the set. `rank`, a `u128` below `C(n, k)`. `out`, a slice whose length `k` is at most `n`.

**Result:** `out` holds the subset in rising order. `combination_unrank(4, 5, &mut out)` with a length of 2 gives `[2, 3]`.

**It fails when:** `out` is longer than `n` (`InvalidInput` for `out`), `rank` is not below `C(n, k)` (`InvalidInput` for `rank`), or `C(n, k)` does not fit in `u128` (`Overflow`). `out` is then unchanged.

**Method:** For each position, it skips blocks of subsets by their binomial size until the rank fits.

**More detail:** If the first item is `v`, the subsets with a smaller first item come first. They form a block of known size, a binomial coefficient. The code subtracts blocks from the rank until the rank fits inside one block. That fixes the first item. It then repeats for the next position. This is the [combinatorial number system](https://en.wikipedia.org/wiki/Combinatorial_number_system) read in reverse.

**How it fits:** [combination_rank](#combination_rank) is the inverse. Use [next_combination](#next_combination) when you want every subset.

**Sources:** Combinatorial number system (web, n.d.), Binomial coefficient (web, n.d.). Method: `docs/methods/combination.md#combination_unrank`. Status: not complete.

### next_combination

**In plain words:** Changes a subset into the next subset of the same size in dictionary order. Use it in a loop to visit every subset once.

**Inputs:** `n`, the size of the set. `items`, a mutable slice in strictly rising order, each item below `n`.

**Result:** `true` when `items` now holds the next subset. `next_combination(4, &mut [0, 3])` gives `[1, 2]`.

**It fails when:** It has no error type. It returns `false` and resets `items` to `0, 1, ...` when it was the last subset. It also returns `false`, and changes nothing, when `items` is not a valid subset of `0..n`.

**Method:** It finds the rightmost item that can grow, raises it by one, and refills the items after it with the smallest rising run.

**More detail:** Start with the first subset `0, 1, ..., k-1`. Call the function until it returns `false`. You then see every [combination](https://en.wikipedia.org/wiki/Combination) of `k` items exactly one time. Two cases can give `false`: the end of the list, or a bad input. After the end, `items` is the first subset again, so a loop can restart.

**How it fits:** [combination_rank](#combination_rank) and [combination_unrank](#combination_unrank) number the same sequence. [next_permutation](#next_permutation) is the same idea for orderings.

**Sources:** Combination (web, n.d.). Method: `docs/methods/combination.md#next_combination`. Status: not complete.

## Gray codes

A Gray code lists numbers so that each neighbour differs in one bit.

![A table of the numbers 0 to 7 in binary and as Gray codes, with the changed bit marked](../images/gray-code.svg)

### gray_encode

**In plain words:** Turns a number into its Gray code. In a Gray code, two neighbouring numbers differ in exactly one bit.

**Inputs:** `value`, a `u64`. Every value is valid.

**Result:** The Gray code, a `u64`. `gray_encode(3)` is 2.

**It fails when:** It never fails.

**Method:** It computes `value ^ (value >> 1)`: the number XOR the number shifted right by one bit.

**More detail:** Numbers 3 and 4 are `011` and `100` in binary. They differ in all three bits. Their Gray codes are `010` and `110`. They differ in one bit only. Use this when a counter must not show a wrong value while it changes, as on a rotary encoder. This is the binary reflected [Gray code](https://en.wikipedia.org/wiki/Gray_code).

**How it fits:** [gray_decode](#gray_decode) is the inverse. The functions work on one number at a time and use no other function of the library.

**Sources:** Gray code (web, n.d.). Method: `docs/methods/gray.md#gray_encode`. Status: complete.

### gray_decode

**In plain words:** Turns a Gray code back into the number it stands for.

**Inputs:** `code`, a `u64`. Every value is valid.

**Result:** The number whose Gray code is `code`. `gray_decode(2)` is 3. `gray_decode(gray_encode(1000))` is 1000.

**It fails when:** It never fails.

**Method:** It folds the code with XOR and right shifts of 1, 2, 4, 8, 16 and 32 bits.

**More detail:** Each bit of the number is the XOR of all bits of the code from that bit upward. The six shifts spread this running XOR over all 64 bits. The result is the exact inverse of [gray_encode](#gray_encode) for every `u64`. See [Gray code](https://en.wikipedia.org/wiki/Gray_code).

**How it fits:** It undoes [gray_encode](#gray_encode). Use it to read the number back from an encoder reading.

**Sources:** Gray code (web, n.d.). Method: `docs/methods/gray.md#gray_decode`. Status: complete.

## Set partitions and integer partitions

A [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set) splits it into groups. This library writes one as a restricted growth string: a list with one number per item that names its group. The first number is 0. Each later number is at most one above the largest so far. `[0, 1, 0]` puts items 0 and 2 in one group and item 1 in another. The length is at most 25.

### set_partition_rank

**In plain words:** Gives the position of a way to split a set into groups, in dictionary order. The split is written as a restricted growth string.

**Inputs:** `growth`, a slice of `usize` with at most 25 items. The first item is 0. Each later item is at most one above the largest item so far. The empty slice is valid.

**Result:** The rank as a `u128`, counted from 0. `set_partition_rank(&[0, 1, 0])` is 2.

**It fails when:** `growth` is not a valid string or is longer than 25 (`InvalidInput` for `growth`).

**Method:** It builds a table of how many completions each prefix has, and adds up the skipped blocks.

**More detail:** The five strings of length 3 in dictionary order are `000`, `001`, `010`, `011`, `012`. So `010` has rank 2. The table follows the rule that the next item either joins an old group or starts a new one. The total for length `n` is the [Bell number](https://en.wikipedia.org/wiki/Bell_number). The limit of 25 keeps every table entry inside a `u128`.

**How it fits:** [set_partition_unrank](#set_partition_unrank) is the inverse. [next_set_partition](#next_set_partition) walks through the same order.

**Sources:** Bell number (web, n.d.), Partition of a set (web, n.d.). Method: `docs/methods/partition.md#set_partition_rank`. Status: not complete.

### set_partition_unrank

**In plain words:** Builds the restricted growth string at a given position in dictionary order. It writes one way to split a set into groups.

**Inputs:** `rank`, a `u128`. `out`, a slice whose length `n` is at most 25. The length of `out` is the number of items. The rank must be below the number of set partitions of `n` items. An empty `out` accepts rank 0.

**Result:** `out` holds the string. `set_partition_unrank(2, &mut out)` with a length of 3 gives `[0, 1, 0]`.

**It fails when:** `out` is longer than 25 (`InvalidInput` for `out`), or `rank` is too large for that length (`InvalidInput` for `rank`). `out` is then unchanged.

**Method:** At each position, it uses the table of completions to choose the smallest group number whose block holds the rank.

**More detail:** It reverses [set_partition_rank](#set_partition_rank). At each position, a number from 0 up to the current number of groups is allowed. Each choice leaves a known count of completions. The code subtracts these counts from the rank until the rank fits inside one. That fixes the choice. See [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set).

**How it fits:** It is the inverse of [set_partition_rank](#set_partition_rank). Use [next_set_partition](#next_set_partition) to list all splits.

**Sources:** Bell number (web, n.d.), Partition of a set (web, n.d.). Method: `docs/methods/partition.md#set_partition_unrank`. Status: not complete.

### next_set_partition

**In plain words:** Changes a restricted growth string into the next one in dictionary order. Use it in a loop to visit every way to split a set.

**Inputs:** `growth`, a mutable slice of `usize` with at most 25 items. It must be a valid restricted growth string.

**Result:** `true` when `growth` now holds the next string. `[0, 0, 1]` becomes `[0, 1, 0]`.

**It fails when:** It has no error type. It returns `false` and resets `growth` to all zeros at the last string. It returns `false` and changes nothing for an invalid string or a length above 25. The empty string has no successor.

**Method:** It finds the rightmost item that can grow, raises it by one, and sets the items after it to 0.

**More detail:** Start with all zeros: one group that holds every item. Call the function until it returns `false`. You then see every [partition of a set](https://en.wikipedia.org/wiki/Partition_of_a_set) exactly one time. The number of calls is the [Bell number](https://en.wikipedia.org/wiki/Bell_number) minus 1.

**How it fits:** [set_partition_rank](#set_partition_rank) and [set_partition_unrank](#set_partition_unrank) number the same sequence. [next_integer_partition](#next_integer_partition) splits a number, not a set.

**Sources:** Partition of a set (web, n.d.). Method: `docs/methods/partition.md#next_set_partition`. Status: not complete.

### next_integer_partition

**In plain words:** Changes a list of parts that add up to `n` into the next one, from largest to smallest in dictionary order. Use it in a loop to visit every way to write `n` as a sum.

**Inputs:** `parts`, a mutable slice of `usize`. `len`, the number of active parts. The first `len` items must be positive and not rising. Start with `[n]` in a buffer of length `n`.

**Result:** `Some(new_len)`, the new active length, or `None` when no next partition exists (all parts are 1, or `len` is 0). With `parts = [4, 0, 0, 0]` and `len = 1`, the call returns `Some(2)` and `parts` is `[3, 1, 0, 0]`.

**It fails when:** `len` is above the buffer length, or the next partition needs more space (`Length` for `parts`). An active part is 0 or the parts rise (`InvalidInput` for `parts`). `parts` is then unchanged.

**Method:** It lowers the last part that is above 1 by one, and refills the tail with the largest allowed parts.

**More detail:** The [integer partitions](https://en.wikipedia.org/wiki/Partition_(number_theory)) of 4 in this order are `4`, `3+1`, `2+2`, `2+1+1`, `1+1+1+1`. The pivot is the last part above 1. After it drops by one, the freed amount is split into as many pivot-sized parts as fit, plus one smaller part for the remainder. The sum stays `n`. A buffer of length `n` is always enough.

**How it fits:** It is separate from the set functions such as [next_set_partition](#next_set_partition): it splits a number, and no rank function goes with it.

**Sources:** Partition (number theory) (web, n.d.). Method: `docs/methods/partition.md#next_integer_partition`. Status: not complete.

## Necklaces and bracelets

A [necklace](https://en.wikipedia.org/wiki/Necklace_(combinatorics)) of length `n` with `k` symbols is a ring of `n` beads in `k` colours. Turning the ring gives the same necklace. A bracelet is also the same when you flip it over. The symbols are the numbers `0..k`.

### least_rotation

**In plain words:** Finds where the smallest rotation of a list starts. Use it to give each necklace one standard form.

**Inputs:** `items`, a slice of any type that has an order (`Ord`). The empty slice is valid.

**Result:** The smallest start of the rotation that is first in dictionary order. `least_rotation(&[1, 0, 1, 0])` is 1. The empty slice gives 0.

**It fails when:** It never fails. Every ordered slice is valid.

**Method:** It keeps two candidate starts and compares the rotations from them, to drop one candidate at each mismatch.

**More detail:** Rotating `[1, 0, 1, 0]` by one place gives `[0, 1, 0, 1]`, which is the smallest of its four rotations. So the answer is 1. The scan takes linear time and constant space. See [lexicographically minimal string rotation](https://en.wikipedia.org/wiki/Lexicographically_minimal_string_rotation). When two starts give the same rotation, the smaller start is the answer.

**How it fits:** [next_necklace](#next_necklace) needs its input in this standard form. It also uses this function to check that form.

**Sources:** Lexicographically least circular substrings (paper, 1980), Lexicographically minimal string rotation (web, n.d.). Method: `docs/methods/necklace.md#least_rotation`. Status: not complete.

### next_necklace

**In plain words:** Steps to the next necklace in dictionary order. A necklace is a ring of symbols, written from its smallest rotation.

**Inputs:** `k`, the number of symbols (positive). `items`, a mutable slice of symbols below `k` that is already its own least rotation. Start with all zeros.

**Result:** `Ok(true)` when `items` now holds the next necklace. `next_necklace(2, &mut [0, 0, 0])` gives `Ok(true)` and `[0, 0, 1]`. `Ok(false)` at the last necklace, and `items` is reset to zeros. The empty slice has one necklace and gives `Ok(false)`.

**It fails when:** `k` is 0 (`InvalidInput` for `k`), or `items` has a symbol that is not below `k` or is not its least rotation (`InvalidInput` for `items`). `items` is then unchanged.

**Method:** It raises the last symbol that can grow, repeats the prefix over the rest, and tries again until the result is a necklace.

**More detail:** For length 3 and 2 symbols the list is `000`, `001`, `011`, `111`. Each is the smallest rotation of its ring. The refill step copies the prefix again and again over the rest of the ring. See [necklace](https://en.wikipedia.org/wiki/Necklace_(combinatorics)).

**How it fits:** [least_rotation](#least_rotation) gives the standard form that this function expects. [necklace_count](#necklace_count) says how many steps the list has.

**Sources:** unknown; the title is not in the repository (paper, unknown), Necklace (combinatorics) (web, n.d.). Method: `docs/methods/necklace.md#next_necklace`. Status: not complete.

### necklace_count

**In plain words:** Counts the necklaces of length `n` that use `k` symbols, when turning a necklace does not make a new one.

**Inputs:** `n`, the length, from 0. `k`, the number of symbols, at least 1.

**Result:** The count as a `u128`. `necklace_count(6, 2)` is 14. The empty ring (`n = 0`) counts as one.

**It fails when:** `k` is 0 (`InvalidInput` for `k`), or the count does not fit in `u128` (`Overflow`). The function returns `Overflow` for `n` of 256 or more when `k` is 2 or more.

**Method:** It sums `phi(d) * k^(n/d)` over the divisors `d` of `n` and divides by `n`, with exact arithmetic.

**More detail:** [Burnside's lemma](https://en.wikipedia.org/wiki/Burnside%27s_lemma) counts rings by averaging the number of colourings that each turn leaves unchanged. A turn that splits the ring into `n/d` cycles leaves `k^(n/d)` colourings fixed, and `phi(d)` turns are of that kind. Here `phi` is [Euler's totient function](https://en.wikipedia.org/wiki/Euler%27s_totient_function). The code keeps the sum as a quotient and a remainder, so a sum that is too large for `u128` before the division still works when the final count fits.

**How it fits:** [bracelet_count](#bracelet_count) also treats a flipped ring as the same. [next_necklace](#next_necklace) lists the necklaces that this function counts.

**Sources:** Burnside's lemma (web, n.d.), Euler's totient function (web, n.d.). Method: `docs/methods/necklace.md#necklace_count`. Status: not complete.

### bracelet_count

**In plain words:** Counts the bracelets of length `n` that use `k` symbols. A bracelet is a necklace that you may also flip over.

**Inputs:** `n`, the length, from 0. `k`, the number of symbols, at least 1.

**Result:** The count as a `u128`. `bracelet_count(6, 2)` is 13. The empty ring counts as one.

**It fails when:** `k` is 0 (`InvalidInput` for `k`), or the count does not fit in `u128` (`Overflow`). The function returns `Overflow` for `n` of 256 or more when `k` is 2 or more.

**Method:** It uses Burnside's divisor sum plus the terms for the `n` reflections, and divides by `2n`.

**More detail:** Flips are extra symmetries, so there are `2n` of them in all: `n` turns and `n` flips. An odd `n` has one kind of flip. An even `n` has two kinds. For `n = 6` and 2 symbols there are 14 necklaces but 13 bracelets, since two of the necklaces are mirror images of each other. See [Burnside's lemma](https://en.wikipedia.org/wiki/Burnside%27s_lemma).

**How it fits:** [necklace_count](#necklace_count) is the count for turns only. The count of bracelets is never above the count of necklaces.

**Sources:** Burnside's lemma (web, n.d.). Method: `docs/methods/necklace.md#bracelet_count`. Status: not complete.

## Trees

A labelled tree on `n` vertices has the vertices `0..n`. The code gives its edges as a flat slice of pairs: `[a0, b0, a1, b1, ...]`.

![A tree with 4 vertices and its Pruefer code 1, 1](../images/prufer-tree.svg)

### prufer_encode

**In plain words:** Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.

**Inputs:** `n`, the number of vertices, at least 2. `edges`, a flat slice with exactly `n - 1` pairs. `work`, a mutable slice with at least `n` items (scratch space). `out`, a mutable slice with at least `n - 2` items.

**Result:** `out` holds the code, with `n - 2` numbers. `prufer_encode(4, &[0, 1, 1, 2, 1, 3], &mut work, &mut out)` gives `[1, 1]`. Items of `out` after the code do not change.

**It fails when:** `n` is below 2, an endpoint is not below `n`, an edge joins a vertex to itself, or the edges form a cycle or repeat (`InvalidInput`). The edge count is wrong, or `work` or `out` is too short (`Length`). Each error names its argument. `out` is then unchanged. `work` is scratch space, even on errors.

**Method:** It removes the smallest leaf `n - 2` times and writes down the neighbour of each leaf.

**More detail:** In the picture, vertex 0 is the smallest leaf and its neighbour is 1. After removal, vertex 2 is the smallest leaf and its neighbour is 1. The code is `[1, 1]`. Two vertices stay, so the code needs no more steps. A vertex of degree `d` appears `d - 1` times in the code. By [Cayley's formula](https://en.wikipedia.org/wiki/Cayley%27s_formula), there are `n^(n-2)` labelled trees, one for each code. See [Pruefer sequence](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence).

**How it fits:** [prufer_decode](#prufer_decode) is the inverse.

**Sources:** Pruefer sequence (web, n.d.). Method: `docs/methods/tree.md#prufer_encode`. Status: not complete.

### prufer_decode

**In plain words:** Turns a Pruefer code back into the edges of the labelled tree that it describes.

**Inputs:** `code`, a slice with `m` numbers, each below `m + 2`. `work`, a mutable slice with at least `m + 2` items (scratch space). `out`, a mutable slice with at least `2 * (m + 1)` items.

**Result:** `out` holds the edge pairs of a tree on `m + 2` vertices. `prufer_decode(&[1, 1], &mut work, &mut out)` gives `[0, 1, 2, 1, 1, 3]`, which are the edges `0-1`, `2-1` and `1-3`. The empty code gives `[0, 1]`.

**It fails when:** An entry of `code` is not below `m + 2`, or a buffer size does not fit `usize` (`InvalidInput`). `work` or `out` is too short (`Length`). Each error names its argument. `out` is then unchanged.

**Method:** It counts how often each vertex occurs, then takes the smallest leaf at each step, joins it to the next code entry, and joins the last two vertices.

**More detail:** A vertex that is not in the code is a leaf. At each step, the smallest leaf joins the next number in the code. That number loses one use. When it has no uses left, it becomes a leaf too. Two vertices stay at the end, and they form the last edge. This reverses the steps of [prufer_encode](#prufer_encode). See [Pruefer sequence](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence).

**How it fits:** It is the inverse of [prufer_encode](#prufer_encode). Use it to build a tree from any list of `m` numbers below `m + 2`.

**Sources:** Pruefer sequence (web, n.d.). Method: `docs/methods/tree.md#prufer_decode`. Status: not complete.

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
