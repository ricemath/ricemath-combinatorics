# Store a labelled tree as a short code

To store a labelled tree on `n` vertices as a list of `n - 2` numbers, call `prufer_encode`. To get the edges back, call `prufer_decode`. The list is the Pruefer code of the tree.

## Example in Rust

```rust
use ricemath_combinatorics::{prufer_decode, prufer_encode};

// A tree with 4 vertices: vertex 1 joins 0, 2 and 3. Each edge is a pair of vertices.
let edges = [0, 1, 1, 2, 1, 3];
let mut work = [0; 4];
let mut code = [0; 2];
prufer_encode(4, &edges, &mut work, &mut code).unwrap();
println!("code {code:?}");

// Read the edges back from the code.
let mut back = [0; 6];
prufer_decode(&code, &mut work, &mut back).unwrap();
println!("edges {back:?}");
```

```text
code [1, 1]
edges [0, 1, 2, 1, 1, 3]
```

## Python

```python
>>> import pyrmathcombinatorics as rc
>>> rc.prufer_encode(4, [0, 1, 1, 2, 1, 3])
[1, 1]
```

## Inputs

| Input | Unit | Range | Outside the range |
| --- | --- | --- | --- |
| `n` | vertices | at least 2 | `InvalidInput` for `n` |
| `edges` | vertex labels, flat pairs | exactly `n - 1` pairs, each label below `n`, no loop, no repeat | `InvalidInput`, or `Length` for a wrong count |
| `work` | scratch items | at least `n` | `Length` for `work` |
| `out` | numbers | at least `n - 2` (encode) or `2 * (n - 1)` (decode) | `Length` for `out` |
| `code` | vertex labels | each below `m + 2` for `m` entries | `InvalidInput` for `code` |

## Errors

- `InvalidInput`: `n` is below 2, a label is not below `n`, an edge joins a vertex to itself, or the edges form a cycle or repeat.
- `Length`: the edge count is wrong, or `work` or `out` is too short.
- `out` is unchanged when a call fails.

## Pitfalls

- The edges are a flat list `[a0, b0, a1, b1, ...]`, not a list of pairs.
- `prufer_decode` can return the edges in another order or with the ends swapped. The tree is the same.
- Vertex labels start at 0.

## Related

- Functions: [prufer_encode](../pages/functions.md#prufer_encode), [prufer_decode](../pages/functions.md#prufer_decode).
- Pages: [guide index](index.md).
