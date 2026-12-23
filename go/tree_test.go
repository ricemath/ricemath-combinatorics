package combinatorics

import (
	"math"
	"os"
	"regexp"
	"slices"
	"sort"
	"strings"
	"testing"
)

// edgeSet gives the sorted list of edges with each pair ordered.
func edgeSet(edges []int) [][2]int {
	var set [][2]int
	for i := 0; i+1 < len(edges); i += 2 {
		a, b := edges[i], edges[i+1]
		set = append(set, [2]int{min(a, b), max(a, b)})
	}
	sort.Slice(set, func(i, j int) bool { return slices.Compare(set[i][:], set[j][:]) < 0 })
	return set
}

func TestReplayEveryPruferFixture(t *testing.T) {
	replay(t, "prufer_encode", func(r row) (string, error) {
		n := atoi(t, r.args[0])
		edges := list[int](t, r.args[1])
		work := make([]int, n+1)
		out := slices.Repeat([]int{-1}, max(n-2, 0)+1)
		if err := PruferEncode(n, edges, work, out); err != nil {
			return "", err
		}
		code := out[:n-2]
		if out[n-2] != -1 {
			t.Errorf("the tail of out changed")
		}
		back := make([]int, 2*(n-1))
		mustNil(t, PruferDecode(code, work, back))
		if !slices.Equal(edgeSet(back), edgeSet(edges)) {
			t.Errorf("decode %v gave %v, want %v", code, back, edges)
		}
		return joinInts(code), nil
	})
}

func TestCodesAndEdgeSetsRoundTripBeyondFixtures(t *testing.T) {
	for _, n := range []int{2, 6, 7, 12, 33} {
		for seed := range 50 {
			code := make([]int, n-2)
			for i := range code {
				code[i] = (seed + i*i + i*seed) % n
			}
			work := make([]int, n+1)
			edges := slices.Repeat([]int{math.MaxInt}, 2*(n-1)+2)
			mustNil(t, PruferDecode(code, work, edges))
			assertInts(t, edges[2*(n-1):], []int{math.MaxInt, math.MaxInt})
			original := slices.Clone(edges[:2*(n-1)])
			edges = edges[:2*(n-1)]
			slices.Reverse(edges)
			encoded := slices.Repeat([]int{math.MaxInt}, n)
			mustNil(t, PruferEncode(n, edges, work, encoded))
			assertInts(t, encoded[:n-2], code)
			for _, x := range encoded[n-2:] {
				if x != math.MaxInt {
					t.Fatalf("n=%d: tail of out changed", n)
				}
			}
			mustNil(t, PruferDecode(encoded[:n-2], work, edges))
			if !slices.Equal(edgeSet(edges), edgeSet(original)) {
				t.Fatalf("n=%d seed=%d: edge sets differ", n, seed)
			}
		}
	}
}

func TestInvalidTreesCodesAndBuffersNameTheArgument(t *testing.T) {
	work := make([]int, 5)
	out := slices.Repeat([]int{99}, 8)
	for _, edges := range [][]int{
		{0, 1, 1, 2, 2, 0, 3, 4},
		{0, 1, 1, 0, 2, 3, 3, 4},
		{0, 0, 0, 1, 1, 2, 2, 3},
		{0, 1, 1, 2, 2, 3, 3, 5},
		{0, 1, 1, 2, 2, 3, 3, math.MaxInt},
		{0, 1, 1, 2, 2, 3, 3, -1},
	} {
		assertArgument(t, PruferEncode(5, edges, work, out), "edges")
		assertInts(t, out, slices.Repeat([]int{99}, 8))
	}
	for _, n := range []int{0, 1, -3} {
		assertArgument(t, PruferEncode(n, nil, work, out), "n")
	}
	assertArgument(t, PruferEncode(3, []int{0, 1, 1}, work, out), "edges")
	for _, code := range [][]int{{3}, {math.MaxInt}, {-1}} {
		assertArgument(t, PruferDecode(code, work, out), "code")
		assertInts(t, out, slices.Repeat([]int{99}, 8))
	}
}

func TestShortBuffersNameTheArgumentAndPreserveOutput(t *testing.T) {
	work := make([]int, 5)
	out := slices.Repeat([]int{99}, 8)
	for n := range 3 {
		assertArgument(t, PruferDecode([]int{0}, work[:n], out), "work")
		assertArgument(t, PruferEncode(3, []int{0, 1, 0, 2}, work[:n], out), "work")
	}
	for n := range 4 {
		assertArgument(t, PruferDecode([]int{0}, work, out[:n]), "out")
	}
	assertArgument(t, PruferEncode(3, []int{0, 1, 0, 2}, work, nil), "out")
	assertInts(t, out, slices.Repeat([]int{99}, 8))
	if PruferEncode(math.MaxInt, nil, work, out) == nil {
		t.Error("a huge n must fail")
	}
}

// rustPublicFunctions gives the top-level pub fn names of a Rust file before
// its test module.
func rustPublicFunctions(t *testing.T, path string) []string {
	t.Helper()
	data, err := os.ReadFile(path) //nolint:gosec // the path is a fixed name built by this test
	if err != nil {
		t.Fatal(err)
	}
	text := string(data)
	if i := strings.Index(text, "#[cfg(test)]"); i >= 0 {
		text = text[:i]
	}
	matches := regexp.MustCompile(`(?m)^pub (?:const )?fn (\w+)`).FindAllStringSubmatch(text, -1)
	names := make([]string, 0, len(matches))
	for _, m := range matches {
		names = append(names, m[1])
	}
	return names
}

// TestEveryRustFunctionHasAGoFunction fails when a Rust function has no Go port.
func TestEveryRustFunctionHasAGoFunction(t *testing.T) {
	ports := map[string]any{
		"inverse": Inverse, "compose": Compose, "inversions": Inversions,
		"is_even": IsEven, "cycle_type": CycleType, "order": Order,
		"combination_rank": CombinationRank, "combination_unrank": CombinationUnrank,
		"next_combination": NextCombination,
		"gray_encode":      GrayEncode, "gray_decode": GrayDecode,
		"least_rotation": LeastRotation, "next_necklace": NextNecklace,
		"necklace_count": NecklaceCount, "bracelet_count": BraceletCount,
		"set_partition_rank": SetPartitionRank, "set_partition_unrank": SetPartitionUnrank,
		"next_set_partition": NextSetPartition, "next_integer_partition": NextIntegerPartition,
		"rank": Rank, "unrank": Unrank, "next_permutation": NextPermutation[int],
		"prufer_encode": PruferEncode, "prufer_decode": PruferDecode,
	}
	found := make([]string, 0, len(ports))
	for _, f := range []string{"arithmetic", "combination", "gray", "necklace", "partition", "permutation", "tree"} {
		found = append(found, rustPublicFunctions(t, "../src/"+f+".rs")...)
	}
	have := make([]string, 0, len(ports))
	for name, fn := range ports {
		if fn == nil {
			t.Errorf("%s: nil port", name)
		}
		have = append(have, name)
	}
	sort.Strings(found)
	sort.Strings(have)
	if len(found) != 24 || !slices.Equal(found, have) {
		t.Errorf("Rust functions %v, Go ports %v", found, have)
	}
}
