package combinatorics

import "math/big"

func rotatedIndex(index, offset, n int) int {
	if offset >= n-index {
		return offset - (n - index)
	}
	return index + offset
}

// LeastRotation returns the smallest start of the lexicographically least
// rotation of items. It runs in linear time with constant space. The empty
// slice returns zero. The unit is an index. It has no errors.
func LeastRotation(items []int) int {
	n := len(items)
	i, j, offset := 0, 1, 0
	for i < n && j < n && offset < n {
		a := items[rotatedIndex(i, offset, n)]
		b := items[rotatedIndex(j, offset, n)]
		switch {
		case a == b:
			offset++
		case a > b:
			i += offset + 1
			if i <= j {
				i = j + 1
			}
			offset = 0
		default:
			j += offset + 1
			if j <= i {
				j = i + 1
			}
			offset = 0
		}
	}
	return min(i, j)
}

func checkAlphabet(k int) error {
	if k <= 0 {
		return &InvalidInputError{Name: "k", Reason: "must be positive"}
	}
	return nil
}

func necklaceItemsError() error {
	return &InvalidInputError{Name: "items", Reason: "must be a least rotation with symbols below k"}
}

// NextNecklace writes the next necklace in lexicographic order over 0..k. A
// necklace is its least rotation. Start with all zeros. At the last necklace it
// resets items to zero and returns false. The empty slice has one necklace and
// returns false. The unit is a necklace.
//
// Errors: InvalidInputError for k not positive (name k), or for items outside
// the alphabet or not in least rotation (name items). An error leaves items
// unchanged.
func NextNecklace(k int, items []int) (bool, error) {
	if err := checkAlphabet(k); err != nil {
		return false, err
	}
	for _, x := range items {
		if x < 0 || x >= k {
			return false, necklaceItemsError()
		}
	}
	if LeastRotation(items) != 0 {
		return false, necklaceItemsError()
	}
	for {
		index := len(items) - 1
		for index >= 0 && items[index] >= k-1 {
			index--
		}
		if index < 0 {
			for j := range items {
				items[j] = 0
			}
			return false, nil
		}
		items[index]++
		period := index + 1
		for j := period; j < len(items); j++ {
			items[j] = items[j%period]
		}
		if len(items)%period == 0 {
			return true, nil
		}
	}
}

func totient(n int) int {
	result := n
	for p := 2; p <= n/p; p++ {
		if n%p == 0 {
			result -= result / p
			for n%p == 0 {
				n /= p
			}
		}
	}
	if n > 1 {
		result -= result / n
	}
	return result
}

// burnside adds the terms k^exponent * weight and divides the sum by divisor.
type burnside struct {
	sum      *big.Int
	divisor  *big.Int
	function string
}

func (b *burnside) term(k, exponent, weight int) {
	t := new(big.Int).Exp(big.NewInt(int64(k)), big.NewInt(int64(exponent)), nil)
	t.Mul(t, big.NewInt(int64(weight)))
	b.sum.Add(b.sum, t)
}

func (b *burnside) result() (*big.Int, error) {
	q := new(big.Int).Quo(b.sum, b.divisor)
	if q.BitLen() > 128 {
		return nil, &OverflowError{Function: b.function}
	}
	return q, nil
}

func countOrbits(n, k int, reflection bool, function string) (*big.Int, error) {
	if err := checkAlphabet(k); err != nil {
		return nil, err
	}
	if n == 0 || k == 1 {
		return big.NewInt(1), nil
	}
	// For n >= 256, 2^n / (2n) already exceeds the 128 bit limit.
	if n >= 256 {
		return nil, &OverflowError{Function: function}
	}
	divisor := int64(n)
	if reflection {
		divisor *= 2
	}
	b := &burnside{sum: new(big.Int), divisor: big.NewInt(divisor), function: function}
	for d := 1; d <= n; d++ {
		if n%d == 0 {
			b.term(k, n/d, totient(d))
		}
	}
	if reflection {
		if n%2 == 1 {
			b.term(k, n/2+1, n)
		} else {
			b.term(k, n/2+1, n/2)
			b.term(k, n/2, n/2)
		}
	}
	return b.result()
}

// NecklaceCount counts the necklaces of length n over k symbols, where a
// rotation is not a new necklace: the sum over divisors d of n of
// phi(d) * k^(n/d), divided by n (Burnside). The empty word counts as one. The
// unit is a necklace.
//
// Errors: InvalidInputError (name k) for k not positive; OverflowError if the
// count does not fit in 128 bits.
func NecklaceCount(n, k int) (*big.Int, error) {
	return countOrbits(n, k, false, "necklace_count")
}

// BraceletCount counts the bracelets of length n over k symbols, where a
// rotation or a reflection is not a new bracelet: the necklace sum plus the
// reflection terms, divided by 2n (Burnside). The empty word counts as one. The
// unit is a bracelet.
//
// Errors: InvalidInputError (name k) for k not positive; OverflowError if the
// count does not fit in 128 bits.
func BraceletCount(n, k int) (*big.Int, error) {
	return countOrbits(n, k, true, "bracelet_count")
}
