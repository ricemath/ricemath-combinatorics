package combinatorics

import "math/big"

const combinationRule = "must rise strictly, with each item less than n"

var maxU128 = new(big.Int).Sub(new(big.Int).Lsh(big.NewInt(1), 128), big.NewInt(1))

// binomial gives C(n, k) by exact division. It returns nil when a step does not
// fit in 128 bits.
func binomial(n, k int) *big.Int {
	if k > n {
		return new(big.Int)
	}
	if n-k < k {
		k = n - k
	}
	base := big.NewInt(int64(n - k))
	result := big.NewInt(1)
	for i := int64(1); i <= int64(k); i++ {
		result.Mul(result, new(big.Int).Add(base, big.NewInt(i)))
		if result.Cmp(maxU128) > 0 {
			return nil
		}
		result.Quo(result, big.NewInt(i))
	}
	return result
}

func checkSubset(n int, items []int) bool {
	for i, x := range items {
		if x < 0 || x >= n || (i > 0 && items[i-1] >= x) {
			return false
		}
	}
	return true
}

func combinationOverflow() error { return &OverflowError{Function: "combination"} }

// CombinationRank gives the place of the subset items of 0..n in the
// lexicographic order of all subsets with the same number of items, counted
// from 0. The method is the combinatorial number system. The unit is a subset.
//
// Errors: InvalidInputError (name items) when the items do not rise strictly or
// one is not less than n; OverflowError when a binomial number does not fit in
// 128 bits.
func CombinationRank(n int, items []int) (*big.Int, error) {
	if !checkSubset(n, items) {
		return nil, &InvalidInputError{Name: "items", Reason: combinationRule}
	}
	k := len(items)
	total := binomial(n, k)
	if total == nil {
		return nil, combinationOverflow()
	}
	after := new(big.Int)
	for i, c := range items {
		b := binomial(n-1-c, k-i)
		if b == nil {
			return nil, combinationOverflow()
		}
		after.Add(after, b)
	}
	result := new(big.Int).Sub(total, big.NewInt(1))
	return result.Sub(result, after), nil
}

// CombinationUnrank writes the subset of 0..n with len(out) items and the
// lexicographic rank rank. It is the inverse of CombinationRank. The unit is a
// subset.
//
// Errors: InvalidInputError (name out) when out is longer than n, or (name
// rank) when rank is negative or not less than C(n, k); OverflowError when
// C(n, k) does not fit in 128 bits. out is then unchanged.
func CombinationUnrank(n int, rank *big.Int, out []int) error {
	k := len(out)
	if k > n {
		return &InvalidInputError{Name: "out", Reason: "must not have more items than n"}
	}
	total := binomial(n, k)
	if total == nil {
		return combinationOverflow()
	}
	if rank.Sign() < 0 || rank.Cmp(total) >= 0 {
		return &InvalidInputError{Name: "rank", Reason: "must be less than the number of subsets"}
	}
	values := make([]int, k)
	rest := new(big.Int).Set(rank)
	value := 0
	for i := range values {
		for {
			block := binomial(n-1-value, k-1-i)
			if block == nil {
				return combinationOverflow()
			}
			if rest.Cmp(block) < 0 {
				break
			}
			rest.Sub(rest, block)
			value++
		}
		values[i] = value
		value++
	}
	copy(out, values)
	return nil
}

// NextCombination changes items to the next subset of 0..n in lexicographic
// order and returns true. It returns false when there is no next subset: items
// then holds the first subset 0, 1, ... It returns false and changes nothing
// when items is not a valid subset of 0..n. The unit is a subset. It has no
// errors.
func NextCombination(n int, items []int) bool {
	if !checkSubset(n, items) {
		return false
	}
	k := len(items)
	i := k - 1
	for i >= 0 && items[i] >= n-k+i {
		i--
	}
	if i < 0 {
		for j := range items {
			items[j] = j
		}
		return false
	}
	start := items[i] + 1
	for j := i; j < k; j++ {
		items[j] = start + (j - i)
	}
	return true
}
