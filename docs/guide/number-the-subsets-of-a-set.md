# Number the subsets of a set

To pick `k` items from the set `0..n` and give the pick one number, call `combination_rank`. To get the pick back, call `combination_unrank`. The number counts from 0 in dictionary order. There are `C(n, k)` picks.

## Example in Rust

```rust
use ricemath_combinatorics::combination::{combination_rank, combination_unrank};

// Choose 2 items from the set 0..5. There are C(5, 2) = 10 subsets.
let place = combination_rank(5, &[1, 3]).unwrap();
println!("[1, 3] is number {place} of 10");

let mut back = [0; 2];
combination_unrank(5, place, &mut back).unwrap();
println!("number {place} is {back:?}");
```

```text
[1, 3] is number 5 of 10
number 5 is [1, 3]
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> rc.combination_rank(5, [1, 3])
5
>>> rc.combination_unrank(5, 5, 2)
[1, 3]
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `n` | items in the set | any `usize`; the count must fit `u128` | `Overflow` |
| `items` | item labels | strictly rising, each below `n` | `InvalidInput` for `items` |
| `rank` | place, counted from 0 | below `C(n, k)` | `InvalidInput` for `rank` |
| `out` | item labels | length `k` at most `n` | `InvalidInput` for `out` |

## Errors

- `InvalidInput`: `items` does not rise, an item is not below `n`, `out` is longer than `n`, or `rank` is too large.
- `Overflow`: a binomial number does not fit in `u128`.
- `combination_unrank` leaves `out` unchanged when it fails.

## Pitfalls

- Write the items in rising order. `[3, 1]` is an error.
- The labels start at 0. Ball 1 of a lottery is label 0.
- Order does not matter for a subset, so `[1, 3]` and `[3, 1]` are one pick.

## Related

- Functions: [combination_rank](../pages/functions.md#combination_rank), [combination_unrank](../pages/functions.md#combination_unrank), [next_combination](../pages/functions.md#next_combination).
- Pages: [examples](../pages/examples.md), [guide index](index.md).
