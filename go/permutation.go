package combinatorics

import (
	"cmp"
	"math/big"
	"math/bits"
	"slices"
)

// maxPermutationLen is the longest permutation that Rank and Unrank accept.
const maxPermutationLen = 34

const permutationRule = "must hold each of 0..n one time, with n at most 34"

// Rank gives the lexicographic rank of a permutation of 0..n: the sum over i of
// (number of unused values below item i) * (n-i-1)!, read as the factorial
// number system. Ranks start at zero. The unit is a permutation.
//
// Errors: InvalidInputError (name permutation) when it is longer than 34 or does
// not hold each of 0..n one time.
func Rank(permutation []int) (*big.Int, error) {
	n := len(permutation)
	if n > maxPermutationLen {
		return nil, &InvalidInputError{Name: "permutation", Reason: permutationRule}
	}
	var used uint64
	result := new(big.Int)
	step := new(big.Int)
	for i, v := range permutation {
		if v < 0 || v >= n || used>>uint(v)&1 == 1 {
			return nil, &InvalidInputError{Name: "permutation", Reason: permutationRule}
		}
		below := v - bits.OnesCount64(used&(uint64(1)<<uint(v)-1))
		result.Mul(result, step.SetInt64(int64(n-i)))
		result.Add(result, step.SetInt64(int64(below)))
		used |= uint64(1) << uint(v)
	}
	return result, nil
}

// Unrank writes the permutation of 0..len(out) with the lexicographic rank
// rank, by division with factorials. It is the inverse of Rank. The unit is a
// permutation.
//
// Errors: InvalidInputError (name out) when out is longer than 34, or (name rank)
// when rank is negative or not less than the number of permutations. out is then
// unchanged.
func Unrank(rank *big.Int, out []int) error {
	n := len(out)
	if n > maxPermutationLen {
		return &InvalidInputError{Name: "out", Reason: "must have at most 34 items"}
	}
	block := big.NewInt(1)
	for i := 2; i <= n; i++ {
		block.Mul(block, big.NewInt(int64(i)))
	}
	if rank.Sign() < 0 || rank.Cmp(block) >= 0 {
		return &InvalidInputError{Name: "rank", Reason: "must be less than the number of permutations"}
	}
	var used uint64
	rest := new(big.Int).Set(rank)
	skip := new(big.Int)
	for i := range out {
		block.Quo(block, big.NewInt(int64(n-i)))
		skip.QuoRem(rest, block, rest)
		out[i] = nthUnused(used, n, int(skip.Int64()))
		used |= uint64(1) << uint(out[i])
	}
	return nil
}

// nthUnused gives the skip-th value of 0..n that is not set in used.
func nthUnused(used uint64, n, skip int) int {
	for v := range n {
		if used>>uint(v)&1 == 0 {
			if skip == 0 {
				return v
			}
			skip--
		}
	}
	return 0
}

// NextPermutation rearranges items into the next arrangement in lexicographic
// order and returns true. At the last arrangement it reverses items to the
// first one and returns false. Equal items are allowed: each different
// arrangement comes one time. The unit is an arrangement. It has no errors.
func NextPermutation[T cmp.Ordered](items []T) bool {
	rise := -1
	for i := len(items) - 2; i >= 0; i-- {
		if items[i] < items[i+1] {
			rise = i
			break
		}
	}
	if rise < 0 {
		slices.Reverse(items)
		return false
	}
	for j := len(items) - 1; j > rise; j-- {
		if items[j] > items[rise] {
			items[rise], items[j] = items[j], items[rise]
			break
		}
	}
	slices.Reverse(items[rise+1:])
	return true
}
