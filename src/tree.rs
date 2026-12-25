//! Pruefer codes of labelled trees with caller-owned buffers.

use crate::Error;

fn invalid(name: &'static str, reason: &'static str) -> Error {
    Error::InvalidInput { name, reason }
}

fn capacity(name: &'static str, found: usize, expected: usize) -> Result<(), Error> {
    if found < expected {
        Err(Error::Length {
            name,
            expected,
            found,
        })
    } else {
        Ok(())
    }
}

fn pairs(edges: &[usize]) -> impl Iterator<Item = (usize, usize)> + '_ {
    edges
        .chunks_exact(2)
        .filter_map(|pair| pair.first().zip(pair.get(1)).map(|(&a, &b)| (a, b)))
}

fn root(work: &[usize], mut vertex: usize) -> usize {
    while let Some(&parent) = work.get(vertex) {
        if parent == vertex {
            break;
        }
        vertex = parent;
    }
    vertex
}

fn validate_tree(n: usize, edges: &[usize], work: &mut [usize]) -> Result<(), Error> {
    for (i, slot) in work.iter_mut().enumerate() {
        *slot = i;
    }
    for (a, b) in pairs(edges) {
        if a >= n || b >= n || a == b {
            return Err(invalid("edges", "endpoints must be distinct and below n"));
        }
        let (a, b) = (root(work, a), root(work, b));
        if a == b {
            return Err(invalid(
                "edges",
                "must form a tree without cycles or repeated edges",
            ));
        }
        if let Some(slot) = work.get_mut(a) {
            *slot = b;
        }
    }
    Ok(())
}

fn increment(work: &mut [usize], vertex: usize) {
    if let Some(slot) = work.get_mut(vertex) {
        *slot += 1;
    }
}

fn remove_leaf(work: &mut [usize], leaf: usize, vertex: usize) {
    if let Some(slot) = work.get_mut(leaf) {
        *slot = 0;
    }
    if let Some(slot) = work.get_mut(vertex) {
        *slot -= 1;
    }
}

/// Turns a labelled tree into a short list of numbers, its Pruefer code. Use it to store or number trees.
///
/// Encodes a tree on `0..n` by removing its smallest leaf at each step.
/// `edges` contains exactly `n - 1` pairs in a flat slice. Requires `n >= 2`,
/// at least `n` work slots, and at least `n - 2` output slots.
/// Output and work tails are unchanged. Work is scratch space, including on errors.
///
/// # Errors
/// Returns `InvalidInput` for invalid `n`, endpoints, cycles, or repeated edges.
/// Returns `Length` for a wrong edge count or a short `work` or `out` buffer.
/// Each error names its argument. Errors leave `out` unchanged.
///
/// # How it fits
///
/// [`prufer_decode`] is the inverse. See [Pruefer sequence](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::prufer_encode;
/// let mut work = [0; 4];
/// let mut out = [0; 2];
/// prufer_encode(4, &[0, 1, 1, 2, 1, 3], &mut work, &mut out)?;
/// assert_eq!(out, [1, 1]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/tree.md#prufer_encode`.
/// - Pruefer sequence (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn prufer_encode(
    n: usize,
    edges: &[usize],
    work: &mut [usize],
    out: &mut [usize],
) -> Result<(), Error> {
    if n < 2 {
        return Err(invalid("n", "must be at least two"));
    }
    let edge_len = (n - 1)
        .checked_mul(2)
        .ok_or(invalid("n", "edge length must fit usize"))?;
    if edges.len() != edge_len {
        return Err(Error::Length {
            name: "edges",
            expected: edge_len,
            found: edges.len(),
        });
    }
    capacity("work", work.len(), n)?;
    capacity("out", out.len(), n - 2)?;
    let work = work
        .get_mut(..n)
        .ok_or(invalid("work", "must have n slots"))?;
    // With n-1 edges, absence of cycles also proves connectivity.
    validate_tree(n, edges, work)?;
    work.fill(0);
    for (a, b) in pairs(edges) {
        increment(work, a);
        increment(work, b);
    }
    for slot in out.iter_mut().take(n - 2) {
        let leaf = work
            .iter()
            .position(|&degree| degree == 1)
            .ok_or(invalid("edges", "must form a tree"))?;
        let vertex = pairs(edges)
            .find_map(|(a, b)| {
                let neighbor = if a == leaf {
                    b
                } else if b == leaf {
                    a
                } else {
                    return None;
                };
                work.get(neighbor)
                    .filter(|&&degree| degree > 0)
                    .map(|_| neighbor)
            })
            .ok_or(invalid("edges", "must form a tree"))?;
        *slot = vertex;
        remove_leaf(work, leaf, vertex);
    }
    Ok(())
}

/// Turns a Pruefer code back into the edges of the labelled tree that it describes.
///
/// Decodes a Pruefer code to flat edge pairs on `0..code.len() + 2`.
/// Removes the smallest available leaf at each step. The empty code gives `[0, 1]`.
/// Requires `code.len() + 2` work slots and `2 * (code.len() + 1)` output slots.
/// Output and work tails are unchanged. Work is scratch space.
///
/// # Errors
/// Returns `InvalidInput` for a code entry outside the vertex range, or a code
/// length whose buffer sizes cannot fit usize. Returns `Length` for short
/// `work` or `out`. Each error names its argument. Errors leave `out` unchanged.
///
/// # How it fits
///
/// [`prufer_encode`] is the inverse. See [Pruefer sequence](https://en.wikipedia.org/wiki/Pr%C3%BCfer_sequence).
///
/// # Examples
/// ```
/// use ricemath_combinatorics::prufer_decode;
/// let mut work = [0; 4];
/// let mut out = [0; 6];
/// prufer_decode(&[1, 1], &mut work, &mut out)?;
/// assert_eq!(out, [0, 1, 2, 1, 1, 3]);
/// # Ok::<(), ricemath_combinatorics::Error>(())
/// ```
///
/// # References
///
/// - Kind: algorithm.
/// - Method: `docs/methods/tree.md#prufer_decode`.
/// - Pruefer sequence (web, n.d.): algorithm, missing; nobody read it.
/// - Status: not complete; the source is not yet read (docs/missing-citations.txt).
pub fn prufer_decode(code: &[usize], work: &mut [usize], out: &mut [usize]) -> Result<(), Error> {
    let size_error = invalid("code", "buffer sizes must fit usize");
    let n = code.len().checked_add(2).ok_or(size_error)?;
    let edge_len = (n - 1).checked_mul(2).ok_or(size_error)?;
    if code.iter().any(|&vertex| vertex >= n) {
        return Err(invalid("code", "entries must be below code.len() + 2"));
    }
    capacity("work", work.len(), n)?;
    capacity("out", out.len(), edge_len)?;
    let work = work
        .get_mut(..n)
        .ok_or(invalid("work", "must have code.len() + 2 slots"))?;
    work.fill(1);
    for &vertex in code {
        increment(work, vertex);
    }
    for (&vertex, pair) in code.iter().zip(out.chunks_exact_mut(2)) {
        let leaf = work
            .iter()
            .position(|&degree| degree == 1)
            .ok_or(invalid("code", "must have an available leaf"))?;
        for (slot, value) in pair.iter_mut().zip([leaf, vertex]) {
            *slot = value;
        }
        remove_leaf(work, leaf, vertex);
    }
    if let Some(pair) = out.get_mut(edge_len - 2..edge_len) {
        for (slot, vertex) in pair.iter_mut().zip(
            work.iter()
                .enumerate()
                .filter_map(|(v, &degree)| (degree == 1).then_some(v)),
        ) {
            *slot = vertex;
        }
    }
    Ok(())
}
