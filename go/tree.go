package combinatorics

import "math"

func invalidInput(name, reason string) error {
	return &InvalidInputError{Name: name, Reason: reason}
}

// bufferRoom gives a LengthError when found is below expected.
func bufferRoom(name string, found, expected int) error {
	if found < expected {
		return &LengthError{Name: name, Expected: expected, Found: found}
	}
	return nil
}

// root follows the parent links of work from vertex to a root.
func root(work []int, vertex int) int {
	for vertex < len(work) && work[vertex] != vertex {
		vertex = work[vertex]
	}
	return vertex
}

// validateTree checks the edges with a union-find in work. With n-1 edges, no
// cycle also proves that the graph is connected.
func validateTree(n int, edges, work []int) error {
	for i := range work {
		work[i] = i
	}
	for i := 0; i+1 < len(edges); i += 2 {
		a, b := edges[i], edges[i+1]
		if a < 0 || b < 0 || a >= n || b >= n || a == b {
			return invalidInput("edges", "endpoints must be distinct and below n")
		}
		a, b = root(work, a), root(work, b)
		if a == b {
			return invalidInput("edges", "must form a tree without cycles or repeated edges")
		}
		work[a] = b
	}
	return nil
}

// firstLeaf gives the smallest vertex with degree 1, or -1.
func firstLeaf(work []int) int {
	for v, degree := range work {
		if degree == 1 {
			return v
		}
	}
	return -1
}

// neighbor gives the live neighbour of leaf in edges, or -1.
func neighbor(edges, work []int, leaf int) int {
	for i := 0; i+1 < len(edges); i += 2 {
		a, b := edges[i], edges[i+1]
		other := -1
		if a == leaf {
			other = b
		} else if b == leaf {
			other = a
		}
		if other >= 0 && work[other] > 0 {
			return other
		}
	}
	return -1
}

// PruferEncode writes the Prüfer code of a labelled tree on 0..n into out: it
// removes the smallest leaf n-2 times and writes the neighbour of each. edges
// holds exactly n-1 pairs in a flat slice. It needs n >= 2, at least n work
// slots and at least n-2 output slots. Items of out after the first n-2 and of
// work after the first n are unchanged. work is scratch space, also on errors.
// The unit is a vertex label.
//
// Errors: InvalidInputError for an n below 2 (name n) or an endpoint outside
// 0..n, a cycle or a repeated edge (name edges); LengthError for a wrong edge
// count (name edges) or a short buffer (names work, out). Errors leave out
// unchanged.
func PruferEncode(n int, edges []int, work []int, out []int) error {
	if n < 2 {
		return invalidInput("n", "must be at least two")
	}
	if n > math.MaxInt/2 {
		return invalidInput("n", "edge length must fit int")
	}
	if edgeLen := (n - 1) * 2; len(edges) != edgeLen {
		return &LengthError{Name: "edges", Expected: edgeLen, Found: len(edges)}
	}
	if err := bufferRoom("work", len(work), n); err != nil {
		return err
	}
	if err := bufferRoom("out", len(out), n-2); err != nil {
		return err
	}
	work = work[:n]
	if err := validateTree(n, edges, work); err != nil {
		return err
	}
	clear(work)
	for _, v := range edges {
		work[v]++
	}
	return pruferPeel(edges, work, out[:n-2])
}

// pruferPeel removes the smallest leaf for each slot of out. It writes into a
// copy first, so an error leaves out unchanged.
func pruferPeel(edges, work, out []int) error {
	code := make([]int, len(out))
	for i := range code {
		leaf := firstLeaf(work)
		if leaf < 0 {
			return invalidInput("edges", "must form a tree")
		}
		vertex := neighbor(edges, work, leaf)
		if vertex < 0 {
			return invalidInput("edges", "must form a tree")
		}
		code[i] = vertex
		work[leaf] = 0
		work[vertex]--
	}
	copy(out, code)
	return nil
}

// PruferDecode writes the edges of the labelled tree on 0..len(code)+2 that the
// Prüfer code describes, as flat pairs into out. It removes the smallest
// available leaf at each step. The empty code gives [0, 1]. It needs
// len(code)+2 work slots and 2*(len(code)+1) output slots. Items after these
// are unchanged. work is scratch space. The unit is a vertex label.
//
// Errors: InvalidInputError (name code) for an entry outside the vertex range or
// a length whose buffer sizes do not fit int; LengthError for a short work or
// out. Errors leave out unchanged.
func PruferDecode(code []int, work []int, out []int) error {
	if len(code) > math.MaxInt/2-2 {
		return invalidInput("code", "buffer sizes must fit int")
	}
	n := len(code) + 2
	edgeLen := (n - 1) * 2
	for _, v := range code {
		if v < 0 || v >= n {
			return invalidInput("code", "entries must be below len(code) + 2")
		}
	}
	if err := bufferRoom("work", len(work), n); err != nil {
		return err
	}
	if err := bufferRoom("out", len(out), edgeLen); err != nil {
		return err
	}
	work = work[:n]
	for i := range work {
		work[i] = 1
	}
	for _, v := range code {
		work[v]++
	}
	edges := make([]int, 0, edgeLen)
	for _, v := range code {
		leaf := firstLeaf(work)
		if leaf < 0 {
			return invalidInput("code", "must have an available leaf")
		}
		edges = append(edges, leaf, v)
		work[leaf] = 0
		work[v]--
	}
	for v, degree := range work {
		if degree == 1 {
			edges = append(edges, v)
		}
	}
	copy(out, edges)
	return nil
}
