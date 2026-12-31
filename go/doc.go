// Package combinatorics numbers, lists and counts small collections of
// objects: permutations, subsets, set partitions, necklaces, bracelets,
// Gray codes and labelled trees. It is a pure Go port of the Rust crate of
// this repository and uses the Go standard library only.
//
// Each function writes its result into a slice the caller gives, or returns
// a value and an error.
//
// Example: the inverse of a permutation.
//
//	out := make([]int, 3)
//	err := combinatorics.Inverse([]int{2, 0, 1}, out)
//	// out is [1 2 0] and err is nil.
//
// The functions are listed, with their errors and a checked example, in the
// Go guide at docs/go.md of this repository.
package combinatorics
