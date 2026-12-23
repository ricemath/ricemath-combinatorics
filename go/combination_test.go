package combinatorics

import (
	"errors"
	"math/big"
	"testing"
)

func TestReplayCombinationRankAndUnrank(t *testing.T) {
	rep := replay(t, "combination_rank", func(r row) (string, error) {
		n := atoi(t, r.args[0])
		items := list[int](t, r.args[1])
		place, err := CombinationRank(n, items)
		if err != nil {
			return "", err
		}
		out := make([]int, len(items))
		mustNil(t, CombinationUnrank(n, place, out))
		assertInts(t, out, items)
		return place.String(), nil
	})
	if rep.Rows <= 100 {
		t.Errorf("rows %d, want more than 100", rep.Rows)
	}
}

func TestNextCombinationVisitsTheRanksInOrder(t *testing.T) {
	for n := 0; n <= 11; n++ {
		for k := 0; k <= n; k++ {
			items := identity(k)
			place := big.NewInt(0)
			for {
				got, err := CombinationRank(n, items)
				if err != nil || got.Cmp(place) != 0 {
					t.Fatalf("rank(%d, %v) = %v %v, want %v", n, items, got, err, place)
				}
				out := make([]int, k)
				mustNil(t, CombinationUnrank(n, place, out))
				assertInts(t, out, items)
				place.Add(place, big.NewInt(1))
				if !NextCombination(n, items) {
					break
				}
			}
			assertInts(t, items, identity(k))
		}
	}
}

func TestCombinationRankLargeSizes(t *testing.T) {
	items := identity(100)
	for i := range items {
		items[i] += 900
	}
	_, err := CombinationRank(1000, items)
	var oe *OverflowError
	if !errors.As(err, &oe) {
		t.Fatalf("want overflow, got %v", err)
	}
	items = identity(10)
	for i := range items {
		items[i] += 990
	}
	place, err := CombinationRank(1000, items)
	mustNil(t, err)
	out := make([]int, 10)
	mustNil(t, CombinationUnrank(1000, place, out))
	assertInts(t, out, items)
	if p, err := CombinationRank(1000, nil); err != nil || p.Sign() != 0 {
		t.Errorf("empty rank %v %v", p, err)
	}
}

func TestCombinationUnrankInputRules(t *testing.T) {
	for _, c := range []struct {
		n     int
		items []int
	}{{3, []int{1, 1}}, {3, []int{2, 1}}, {3, []int{3}}, {0, []int{0}}} {
		_, err := CombinationRank(c.n, c.items)
		var in *InvalidInputError
		if !errors.As(err, &in) || in.Name != "items" {
			t.Errorf("rank(%d, %v): %v", c.n, c.items, err)
		}
	}
	out := []int{7, 7}
	var in *InvalidInputError
	if err := CombinationUnrank(4, big.NewInt(6), out); !errors.As(err, &in) || in.Name != "rank" {
		t.Errorf("rank error: %v", err)
	}
	if err := CombinationUnrank(1, big.NewInt(0), out); !errors.As(err, &in) || in.Name != "out" {
		t.Errorf("out error: %v", err)
	}
	assertInts(t, out, []int{7, 7})
	bad := []int{1, 1}
	if NextCombination(3, bad) {
		t.Error("invalid subset must give false")
	}
	assertInts(t, bad, []int{1, 1})
	if NextCombination(0, nil) {
		t.Error("empty subset of 0..0 has no next")
	}
}

func atoi(t *testing.T, s string) int {
	t.Helper()
	v, ok := new(big.Int).SetString(s, 10)
	if !ok || !v.IsInt64() {
		t.Fatalf("not an int: %q", s)
	}
	return int(v.Int64())
}
