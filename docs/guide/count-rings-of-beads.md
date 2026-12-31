# Count rings of beads

To count the different rings of `n` beads in `k` colours, call `necklace_count` when you may only turn the ring. Call `bracelet_count` when you may also flip it over. A bracelet count is never above the necklace count.

## Example in Rust

```rust
use ricemath_combinatorics::{bracelet_count, necklace_count};

// A ring of 6 beads in 2 colours. A necklace may turn; a bracelet may also flip over.
println!("{} necklaces", necklace_count(6, 2).unwrap());
println!("{} bracelets", bracelet_count(6, 2).unwrap());
```

```text
14 necklaces
13 bracelets
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> rc.necklace_count(6, 2)
14
>>> rc.bracelet_count(6, 2)
13
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `n` | beads in the ring | from 0 (the empty ring counts as one); `Overflow` from 256 when `k` is 2 or more | `Overflow` |
| `k` | colours | at least 1 | `InvalidInput` for `k` |

## Errors

- `InvalidInput`: `k` is 0.
- `Overflow`: the count does not fit in `u128`.

## Pitfalls

- A necklace turns but does not flip. Pick the function that fits your object.
- A count of 1 for `n = 0` is the empty ring, not an error.
- The count is exact. Do not convert it to `f32` or `f64`.

## Related

- Functions: [necklace_count](../pages/functions.md#necklace_count), [bracelet_count](../pages/functions.md#bracelet_count), [next_necklace](../pages/functions.md#next_necklace).
- Pages: [examples](../pages/examples.md), [guide index](index.md).
