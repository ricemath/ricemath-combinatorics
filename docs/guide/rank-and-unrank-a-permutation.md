# Rank and unrank a permutation

To turn an ordering of the items `0..n` into one number, call `rank`. To get the ordering back from the number, call `unrank`. The number is the place of the ordering in dictionary order (lexicographic order), counted from 0.

## Example in Rust

```rust
use ricemath_combinatorics::permutation::{rank, unrank};

// Three items, labelled 0, 1 and 2. There are 3! = 6 orderings.
let place = rank(&[2, 0, 1]).unwrap();
println!("[2, 0, 1] is number {place} of 6");

// Build the ordering back from its number.
let mut back = [0; 3];
unrank(place, &mut back).unwrap();
println!("number {place} is {back:?}");
```

```text
[2, 0, 1] is number 4 of 6
number 4 is [2, 0, 1]
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> rc.rank(permutation=[2, 0, 1])
4
>>> rc.unrank(4, 3)
[2, 0, 1]
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `permutation` | item labels, no unit | each of `0..n` one time, `n` at most 34 | `InvalidInput` for `permutation` |
| `rank` | place, counted from 0 | below `n!` | `InvalidInput` for `rank` |
| `out` | item labels | length `n` at most 34 | `InvalidInput` for `out` |

## Errors

- `InvalidInput`: the slice is not a permutation of `0..n`, or `n` is above 34. Check that each label is used one time.
- `unrank` leaves `out` unchanged when it fails.

## Pitfalls

- The ranks start at 0, not at 1.
- The items are the labels `0..n`. Shift your own labels first.
- The rank is a `u128`. Do not store it in a `u64` for `n` above 20.

## Related

- Functions: [rank](../pages/functions.md#rank), [unrank](../pages/functions.md#unrank), [next_permutation](../pages/functions.md#next_permutation).
- Pages: [list every ordering of items](list-every-ordering-of-items.md), [guide index](index.md).
