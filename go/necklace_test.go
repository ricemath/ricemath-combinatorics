package combinatorics

import (
	"errors"
	"math"
	"math/big"
	"slices"
	"strconv"
	"strings"
	"testing"
)

func enumerateNecklaces(t *testing.T, n, k int) [][]int {
	t.Helper()
	items := make([]int, n)
	result := [][]int{slices.Clone(items)}
	for {
		more, err := NextNecklace(k, items)
		mustNil(t, err)
		if !more {
			break
		}
		result = append(result, slices.Clone(items))
	}
	assertInts(t, items, make([]int, n))
	return result
}

func TestReplayNecklaceFixtures(t *testing.T) {
	replay(t, "least_rotation", func(r row) (string, error) {
		return strconv.Itoa(LeastRotation(list[int](t, r.args[0]))), nil
	})
	rep := replayIntArgs(t, "necklace_count", func(a []int) (*big.Int, error) { return NecklaceCount(a[0], a[1]) })
	if rep.Rows == 0 {
		t.Error("no rows")
	}
	replayIntArgs(t, "bracelet_count", func(a []int) (*big.Int, error) { return BraceletCount(a[0], a[1]) })
	replay(t, "necklaces", func(r row) (string, error) {
		parts := make([]string, 0, 8)
		for _, w := range enumerateNecklaces(t, atoi(t, r.args[0]), atoi(t, r.args[1])) {
			parts = append(parts, fmtInts(w))
		}
		return strings.Join(parts, "|"), nil
	})
}

func rotateLeft(w []int, by int) []int {
	return append(slices.Clone(w[by:]), w[:by]...)
}

// wordOf gives the n digits of number in base k, least significant first.
func wordOf(number, n, k int) []int {
	word := make([]int, n)
	for i := range word {
		word[i] = number % k
		number /= k
	}
	return word
}

func TestBraceletCountMatchesExhaustiveWords(t *testing.T) {
	for _, c := range [][2]int{{0, 2}, {6, 2}, {8, 2}, {9, 2}, {6, 4}} {
		n, k := c[0], c[1]
		necklaces := map[string][]int{}
		bracelets := map[string]bool{}
		total := 1
		for range n {
			total *= k
		}
		for number := 0; number < total; number++ {
			word := wordOf(number, n, k)
			best := 0
			for i := 1; i < n; i++ {
				if slices.Compare(rotateLeft(word, i), rotateLeft(word, best)) < 0 {
					best = i
				}
			}
			if got := LeastRotation(word); got != best {
				t.Fatalf("LeastRotation(%v) = %d, want %d", word, got, best)
			}
			w := rotateLeft(word, best)
			necklaces[fmtInts(w)] = w
			rev := slices.Clone(w)
			slices.Reverse(rev)
			rev = rotateLeft(rev, LeastRotation(rev))
			if slices.Compare(rev, w) < 0 {
				w = rev
			}
			bracelets[fmtInts(w)] = true
		}
		want := make([][]int, 0, len(necklaces))
		for _, w := range necklaces {
			want = append(want, w)
		}
		slices.SortFunc(want, slices.Compare[[]int])
		got := enumerateNecklaces(t, n, k)
		if len(got) != len(want) {
			t.Fatalf("n=%d k=%d: %d necklaces, want %d", n, k, len(got), len(want))
		}
		for i := range want {
			assertInts(t, got[i], want[i])
		}
		wantCounts := []int{len(necklaces), len(bracelets)}
		for i, f := range []func(int, int) (*big.Int, error){NecklaceCount, BraceletCount} {
			v, err := f(n, k)
			if err != nil || v.Cmp(big.NewInt(int64(wantCounts[i]))) != 0 {
				t.Errorf("count %d n=%d k=%d: %v %v, want %d", i, n, k, v, err, wantCounts[i])
			}
		}
	}
}

func TestNextNecklaceInvalidInputs(t *testing.T) {
	for _, items := range [][]int{{0, 2}, {1, 0}, {math.MaxInt}} {
		before := slices.Clone(items)
		_, err := NextNecklace(2, items)
		var in *InvalidInputError
		if !errors.As(err, &in) || in.Name != "items" {
			t.Errorf("items %v: %v", before, err)
		}
		assertInts(t, items, before)
	}
	_, err := NextNecklace(0, nil)
	var in *InvalidInputError
	if !errors.As(err, &in) || in.Name != "k" {
		t.Errorf("k: %v", err)
	}
}

func TestBraceletCountBoundaries(t *testing.T) {
	for _, count := range []func(int, int) (*big.Int, error){NecklaceCount, BraceletCount} {
		var in *InvalidInputError
		if _, err := count(1, 0); !errors.As(err, &in) || in.Name != "k" {
			t.Errorf("k=0: %v", err)
		}
		for _, c := range [][2]int{{0, 2}, {math.MaxInt, 1}} {
			if v, err := count(c[0], c[1]); err != nil || v.Cmp(big.NewInt(1)) != 0 {
				t.Errorf("count(%d, %d) = %v %v", c[0], c[1], v, err)
			}
		}
		for _, n := range []int{128, 134} {
			if _, err := count(n, 2); err != nil {
				t.Errorf("count(%d, 2): %v", n, err)
			}
		}
		var oe *OverflowError
		if _, err := count(256, 2); !errors.As(err, &oe) {
			t.Errorf("count(256, 2): %v", err)
		}
		if _, err := count(math.MaxInt, math.MaxInt); !errors.As(err, &oe) {
			t.Errorf("count(max, max): %v", err)
		}
		if v, err := count(1, math.MaxInt); err != nil || v.Cmp(big.NewInt(math.MaxInt)) != 0 {
			t.Errorf("count(1, max) = %v %v", v, err)
		}
	}
}

func TestLeastRotationEmptyAndLongPeriodic(t *testing.T) {
	word := slices.Repeat([]int{7}, 100000)
	if LeastRotation(word) != 0 || LeastRotation(nil) != 0 {
		t.Error("periodic or empty rotation must be 0")
	}
}
