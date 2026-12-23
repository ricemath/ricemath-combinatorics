package combinatorics

import (
	"math/big"
	"slices"
	"strings"
	"testing"
)

func TestRankAndUnrankReplayTheFixtures(t *testing.T) {
	replay(t, "permutation_rank", func(r row) (string, error) {
		p := list[int](t, r.args[0])
		v, err := Rank(p)
		if err != nil {
			return "", err
		}
		back := make([]int, len(p))
		mustNil(t, Unrank(v, back))
		if len(p) > 0 {
			assertInts(t, back, p)
		}
		return v.String(), nil
	})
}

func TestNextVisitsEachArrangementOneTime(t *testing.T) {
	replay(t, "next_permutation", func(r row) (string, error) {
		items := list[int](t, r.args[0])
		start := slices.Clone(items)
		var seen []string
		for {
			seen = append(seen, joinInts(items))
			if !NextPermutation(items) {
				break
			}
		}
		if !slices.IsSorted(items) {
			t.Errorf("the end must sort %v: %v", start, items)
		}
		return strings.Join(seen, "|"), nil
	})
}

func TestNextPermutationOrderAndStrings(t *testing.T) {
	words := []string{"b", "a", "c"}
	slices.Sort(words)
	count := 1
	for NextPermutation(words) {
		count++
	}
	if count != 6 {
		t.Errorf("visited %d, want 6", count)
	}
	one := []int{5}
	if NextPermutation(one) || NextPermutation([]int(nil)) {
		t.Error("a short slice has no successor")
	}
}

func TestPermutationInputRules(t *testing.T) {
	long := make([]int, 35)
	for i := range long {
		long[i] = i
	}
	for _, p := range [][]int{{0, 0}, {1, 2}, {-1, 0}, long} {
		_, err := Rank(p)
		assertArgument(t, err, "permutation")
	}
	assertArgument(t, Unrank(big.NewInt(6), make([]int, 3)), "rank")
	assertArgument(t, Unrank(big.NewInt(-1), make([]int, 3)), "rank")
	out := slices.Repeat([]int{9}, 35)
	assertArgument(t, Unrank(big.NewInt(0), out), "out")
	assertInts(t, out, slices.Repeat([]int{9}, 35))
	// The largest length: the last rank round-trips.
	last := make([]int, 34)
	for i := range last {
		last[i] = 33 - i
	}
	rank, err := Rank(last)
	mustNil(t, err)
	back := make([]int, 34)
	mustNil(t, Unrank(rank, back))
	assertInts(t, back, last)
	assertArgument(t, Unrank(new(big.Int).Add(rank, big.NewInt(1)), back), "rank")
}
