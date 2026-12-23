package combinatorics

import "math/big"

func validatePerm(p []int, name string) error {
	for i, value := range p {
		if value < 0 || value >= len(p) {
			return &InvalidInputError{Name: name, Reason: "must hold each of 0..n one time"}
		}
		for _, earlier := range p[:i] {
			if earlier == value {
				return &InvalidInputError{Name: name, Reason: "must hold each of 0..n one time"}
			}
		}
	}
	return nil
}

func capacity(out []int, expected int) error {
	if len(out) < expected {
		return &LengthError{Name: "out", Expected: expected, Found: len(out)}
	}
	return nil
}

// cycleLength gives the length of the cycle that starts at start, or 0 when
// start is not the smallest point of its cycle. The input is validated first.
func cycleLength(p []int, start int) int {
	current, length := start, 0
	for current < len(p) {
		next := p[current]
		length++
		if next <= start {
			if next == start {
				return length
			}
			return 0
		}
		current = next
	}
	return 0
}

func cycleLengths(p []int) []int {
	var result []int
	for start := range p {
		if l := cycleLength(p, start); l > 0 {
			result = append(result, l)
		}
	}
	return result
}

// Inverse writes the inverse of p: out[p[i]] = i.
// Items of out after len(p) are unchanged. The empty permutation is valid.
// The unit is the index of an item.
//
// Errors: InvalidInputError names p if it is not a permutation of 0..len(p);
// LengthError names out if it has fewer than len(p) items. On error, out is
// unchanged.
func Inverse(p []int, out []int) error {
	if err := validatePerm(p, "p"); err != nil {
		return err
	}
	if err := capacity(out, len(p)); err != nil {
		return err
	}
	for i, value := range p {
		out[value] = i
	}
	return nil
}

// Compose writes the product out[i] = p[q[i]] of two permutations of the same
// length. Items of out after len(p) are unchanged. Empty inputs are valid.
// The unit is the index of an item.
//
// Errors: InvalidInputError names p or q if it is not a permutation;
// LengthError names q if its length differs from len(p), or out if it has
// fewer than len(p) items. On error, out is unchanged.
func Compose(p []int, q []int, out []int) error {
	if err := validatePerm(p, "p"); err != nil {
		return err
	}
	if len(q) != len(p) {
		return &LengthError{Name: "q", Expected: len(p), Found: len(q)}
	}
	if err := validatePerm(q, "q"); err != nil {
		return err
	}
	if err := capacity(out, len(p)); err != nil {
		return err
	}
	for i, index := range q {
		out[i] = p[index]
	}
	return nil
}

// Inversions counts the pairs i < j with p[i] > p[j]. The empty input has zero
// pairs. The unit is a pair of items.
//
// Errors: InvalidInputError names p if it is not a permutation of 0..len(p);
// OverflowError if the count does not fit in uint64.
func Inversions(p []int) (uint64, error) {
	if err := validatePerm(p, "p"); err != nil {
		return 0, err
	}
	var count uint64
	for i, value := range p {
		for _, later := range p[i+1:] {
			if value > later {
				if count == ^uint64(0) {
					return 0, &OverflowError{Function: "inversions"}
				}
				count++
			}
		}
	}
	return count, nil
}

// IsEven tells whether the number of inversions of p is even. The parity is
// len(p) minus the number of cycles, taken mod 2. The empty input is even.
// The unit is a cycle.
//
// Errors: InvalidInputError names p if it is not a permutation of 0..len(p).
func IsEven(p []int) (bool, error) {
	if err := validatePerm(p, "p"); err != nil {
		return false, err
	}
	return (len(p)-len(cycleLengths(p)))%2 == 0, nil
}

// CycleType writes the cycle lengths of p, largest first, and returns their
// count. Fixed points have length one. The empty input has no cycles. Only the
// first returned-count items of out change. The unit is an item of p.
//
// Errors: InvalidInputError names p if it is not a permutation of 0..len(p);
// LengthError names out if it has fewer items than the number of cycles. On
// error, out is unchanged.
func CycleType(p []int, out []int) (int, error) {
	if err := validatePerm(p, "p"); err != nil {
		return 0, err
	}
	lengths := cycleLengths(p)
	count := len(lengths)
	if err := capacity(out, count); err != nil {
		return 0, err
	}
	copy(out, lengths)
	head := out[:count]
	for i := 1; i < count; i++ {
		for j := i; j > 0 && head[j-1] < head[j]; j-- {
			head[j-1], head[j] = head[j], head[j-1]
		}
	}
	return count, nil
}

// Order returns the least common multiple of the cycle lengths of p: the least
// positive power of p that is the identity. The empty input has order one. The
// unit is a repeat of p.
//
// Errors: InvalidInputError names p if it is not a permutation of 0..len(p);
// OverflowError if the order does not fit in 128 bits.
func Order(p []int) (*big.Int, error) {
	if err := validatePerm(p, "p"); err != nil {
		return nil, err
	}
	result := big.NewInt(1)
	for _, l := range cycleLengths(p) {
		length := big.NewInt(int64(l))
		g := new(big.Int).GCD(nil, nil, result, length)
		result.Quo(result, g)
		result.Mul(result, length)
		if result.BitLen() > 128 {
			return nil, &OverflowError{Function: "order"}
		}
	}
	return result, nil
}
