package combinatorics

import (
	"math"
	"math/big"
	"slices"
)

// partitionLimit is the longest restricted growth string that the functions accept.
const partitionLimit = 25

// validGrowth reports whether growth is a restricted growth string of at most
// partitionLimit items: each item is at most one above the largest item before it.
func validGrowth(growth []int) bool {
	if len(growth) > partitionLimit {
		return false
	}
	blocks := 0
	for _, v := range growth {
		if v < 0 || v > blocks {
			return false
		}
		blocks = max(blocks, v+1)
	}
	return true
}

// partitionCounts gives table[r][b], the number of ways to finish a string with
// r items left and b blocks open: C(r, b) = b C(r-1, b) + C(r-1, b+1). Only
// entries with r + b <= n are filled. All fit in 64 bits for n <= 25.
func partitionCounts(n int) [partitionLimit + 1][partitionLimit + 2]uint64 {
	var table [partitionLimit + 1][partitionLimit + 2]uint64
	for b := range table[0] {
		table[0][b] = 1
	}
	for r := 1; r <= n; r++ {
		for b := 0; b <= n-r; b++ {
			table[r][b] = uint64(b)*table[r-1][b] + table[r-1][b+1]
		}
	}
	return table
}

// SetPartitionRank gives the position of growth among the restricted growth
// strings of the same length, in lexicographic order. Ranks start at zero; the
// empty string has rank zero. The unit is a set partition.
//
// Errors: InvalidInputError (name growth) for an invalid string or a length
// above 25.
func SetPartitionRank(growth []int) (*big.Int, error) {
	if !validGrowth(growth) {
		return nil, &InvalidInputError{
			Name:   "growth",
			Reason: "must be a restricted growth string with at most 25 items",
		}
	}
	table := partitionCounts(len(growth))
	var rank uint64
	blocks := 0
	for i, v := range growth {
		rank += uint64(max(v, 0)) * table[len(growth)-i-1][blocks]
		blocks = max(blocks, v+1)
	}
	return new(big.Int).SetUint64(rank), nil
}

// SetPartitionUnrank writes the restricted growth string with rank rank and
// length len(out). It is the inverse of SetPartitionRank. The unit is a set
// partition. An empty out accepts rank zero.
//
// Errors: InvalidInputError (name out) when out is longer than 25, or (name
// rank) when rank is negative or not less than the number of strings for that
// length. out is then unchanged.
func SetPartitionUnrank(rank *big.Int, out []int) error {
	n := len(out)
	if n > partitionLimit {
		return &InvalidInputError{Name: "out", Reason: "must have at most 25 items"}
	}
	table := partitionCounts(n)
	if rank.Sign() < 0 || !rank.IsUint64() || rank.Uint64() >= table[n][0] {
		return &InvalidInputError{
			Name:   "rank",
			Reason: "must be less than the number of set partitions for len(out)",
		}
	}
	rest := rank.Uint64()
	blocks := 0
	for i := range out {
		block := table[n-i-1][blocks]
		value := 0
		for value < blocks && rest >= block {
			rest -= block
			value++
		}
		out[i] = value
		blocks = max(blocks, value+1)
	}
	return nil
}

// NextSetPartition changes growth to the next restricted growth string in
// lexicographic order and returns true. At the last string it resets growth to
// all zeros and returns false. It returns false and changes nothing for an
// invalid string or a length above 25. The empty string has no successor. The
// unit is a set partition. It has no errors.
func NextSetPartition(growth []int) bool {
	if !validGrowth(growth) {
		return false
	}
	blocks := 0
	step := -1
	for i, v := range growth {
		if v < blocks {
			step = i
		}
		blocks = max(blocks, v+1)
	}
	if step < 0 {
		clear(growth)
		return false
	}
	growth[step]++
	clear(growth[step+1:])
	return true
}

// checkParts checks the active prefix of parts: positive and nonincreasing.
func checkParts(active []int) error {
	prev := math.MaxInt
	for _, p := range active {
		if p <= 0 || prev < p {
			return &InvalidInputError{
				Name:   "parts",
				Reason: "active parts must be positive and nonincreasing",
			}
		}
		prev = p
	}
	return nil
}

// NextIntegerPartition changes parts[:length] into the next integer partition
// in descending lexicographic order. The active prefix must hold positive,
// nonincreasing parts. Start with [n] in a buffer of length n to visit every
// partition of n. It returns the new active length and true, or 0 and false
// for all ones or an empty prefix (parts is then unchanged). Items after the
// new active prefix are unchanged. The unit is a part of the sum.
//
// Errors: LengthError (name parts) when length is above len(parts) or the
// successor needs more space; InvalidInputError (name parts) for a zero part or
// an increase, and (name len) for a negative length. Errors leave parts
// unchanged.
func NextIntegerPartition(parts []int, length int) (int, bool, error) {
	if length < 0 {
		return 0, false, &InvalidInputError{Name: "len", Reason: "must not be negative"}
	}
	if length > len(parts) {
		return 0, false, &LengthError{Name: "parts", Expected: length, Found: len(parts)}
	}
	if err := checkParts(parts[:length]); err != nil {
		return 0, false, err
	}
	pivot, value := -1, 0
	for i, p := range slices.Backward(parts[:length]) {
		if p > 1 {
			pivot, value = i, p-1
			break
		}
	}
	if pivot < 0 {
		return 0, false, nil
	}
	rest := length - pivot
	full, tail := rest/value, rest%value
	needed := pivot + 1 + full
	if tail != 0 {
		needed++
	}
	if needed > len(parts) {
		return 0, false, &LengthError{Name: "parts", Expected: needed, Found: len(parts)}
	}
	for i := pivot; i < needed; i++ {
		if i+1 == needed && tail != 0 {
			parts[i] = tail
		} else {
			parts[i] = value
		}
	}
	return needed, true, nil
}
