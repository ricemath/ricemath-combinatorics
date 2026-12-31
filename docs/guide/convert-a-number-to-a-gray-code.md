# Convert a number to a Gray code

To write a number so that its neighbour differs in one bit only, call `gray_encode`. To get the number back, call `gray_decode`. Use a Gray code when a counter must not show a wrong value while it changes, as on a rotary encoder.

## Example in Rust

```rust
use ricemath_combinatorics::{gray_decode, gray_encode};

// 3 is 011 and 4 is 100 in binary: three bits change.
// Their Gray codes differ in one bit only.
let (a, b) = (gray_encode(3), gray_encode(4));
println!("gray_encode(3) = {a:03b}, gray_encode(4) = {b:03b}");
println!("gray_decode({b}) = {}", gray_decode(b));
```

```text
gray_encode(3) = 010, gray_encode(4) = 110
gray_decode(6) = 4
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> rc.gray_encode(3)
2
>>> rc.gray_encode(4)
6
>>> rc.gray_decode(6)
4
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `value` | whole number, no unit | any `u64` | none; every value is valid |
| `code` | Gray code of a number | any `u64` | none; every value is valid |

## Errors

- None. Both functions never fail.

## Pitfalls

- The functions work on one number at a time, as `u64`. A wider number needs a split.
- A Gray code is not the binary number. Do not add or compare codes as numbers.
- This is the binary reflected code: `value ^ (value >> 1)`.

## Related

- Functions: [gray_encode](../pages/functions.md#gray_encode), [gray_decode](../pages/functions.md#gray_decode).
- Pages: [guide index](index.md).
