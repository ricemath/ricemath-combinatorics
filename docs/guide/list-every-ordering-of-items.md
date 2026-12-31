# List every ordering of items

To visit each ordering of a list, one after the other, start with the items in rising order and call `next_permutation` until it answers `false`. Items that repeat are allowed. Each distinct ordering shows up one time.

## Example in Rust

```rust
use ricemath_combinatorics::permutation::next_permutation;

// Start with the items in rising order. Equal items are allowed.
let mut items = [1, 2, 3];
let mut seen = 1;
println!("{items:?}");
while next_permutation(&mut items) {
    seen += 1;
    println!("{items:?}");
}
println!("{seen} orderings; the list is back at {items:?}");
```

```text
[1, 2, 3]
[1, 3, 2]
[2, 1, 3]
[2, 3, 1]
[3, 1, 2]
[3, 2, 1]
6 orderings; the list is back at [1, 2, 3]
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> list(rc.permutations([1, 2, 3]))[:2]
[[1, 2, 3], [1, 3, 2]]
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `items` | any type with an order (`Ord`) | any length; equal items allowed | no error; `false` at the last ordering |

## Errors

- `next_permutation` has no error type. It returns `false` when the list was the last ordering. It then sets the list to the first ordering, in rising order.

## Pitfalls

- Start from the sorted list, or you miss the orderings that come before it.
- The count of orderings grows as `n!`. Ten items give 3628800 orderings.
- With equal items, the count is lower than `n!`.

## Related

- Functions: [next_permutation](../pages/functions.md#next_permutation), [rank](../pages/functions.md#rank).
- Pages: [rank and unrank a permutation](rank-and-unrank-a-permutation.md), [guide index](index.md).
