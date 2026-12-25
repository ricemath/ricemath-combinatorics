# Methods: tree

A labelled tree has the vertices `0..n`. Edges are a flat slice of pairs. Both functions use caller buffers and are O(n²).

## prufer_encode

**What it calculates.** The Pruefer code of the tree: `n - 2` numbers.

**Steps.** `InvalidInput` for `n < 2`. `Length` for `edges` if it does not hold `n - 1` pairs, and for `work` (needs `n`) or `out` (needs `n - 2`). Check the edges with a parent array in `work`: each endpoint must be below `n` and the two endpoints must differ; the roots of the two endpoints must differ (else `InvalidInput`, a cycle or a repeated edge); then join the roots. With `n - 1` edges and no cycle the graph is a tree. Then clear `work` and count the degree of each vertex. Repeat `n - 2` times: take the smallest vertex of degree 1 (the leaf), find the neighbour on an edge of the leaf that still has a degree above 0, write the neighbour to `out`, set the leaf degree to 0 and lower the neighbour degree by 1.

**Range and errors.** As above. `work` is scratch space, also on an error.

**Source.** The cited page was not read; no derivation yet. Gap list.

## prufer_decode

**What it calculates.** The edges of the tree with a given code of length `m`, on `m + 2` vertices.

**Steps.** `InvalidInput` for `code` if an entry is `>= m + 2` or the sizes do not fit `usize`. `Length` for `work` (needs `m + 2`) or `out` (needs `2 * (m + 1)`). Set each degree to 1, and add 1 for each time a vertex is in the code. For each code entry, take the smallest vertex of degree 1 (the leaf), write the edge (leaf, entry), set the leaf degree to 0 and lower the entry degree by 1. At the end the two vertices of degree 1 are the last edge. The empty code gives `[0, 1]`.

**Source.** The cited page was not read; no derivation yet. Gap list.
