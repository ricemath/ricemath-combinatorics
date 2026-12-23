//go:build cgo

package combinatoricscgo

import (
	"errors"
	"math/big"
	"strconv"
	"strings"
	"sync"
	"testing"

	combinatorics "github.com/ricemath/ricemath-combinatorics/go"
	"github.com/ricemath/ricemath-combinatorics/go/internal/fixture"
)

// api holds the functions that the two packages share. The same test code runs
// on the pure Go package and on this package.
type api struct {
	rank          func([]int) (*big.Int, error)
	unrank        func(*big.Int, []int) error
	nextPerm      func([]uint64) bool
	inverse       func([]int, []int) error
	compose       func([]int, []int, []int) error
	inversions    func([]int) (uint64, error)
	isEven        func([]int) (bool, error)
	cycleType     func([]int, []int) (int, error)
	order         func([]int) (*big.Int, error)
	combRank      func(int, []int) (*big.Int, error)
	combUnrank    func(int, *big.Int, []int) error
	nextComb      func(int, []int) bool
	grayEncode    func(uint64) uint64
	grayDecode    func(uint64) uint64
	spRank        func([]int) (*big.Int, error)
	spUnrank      func(*big.Int, []int) error
	nextSP        func([]int) bool
	nextIntPart   func([]int, int) (int, bool, error)
	leastRotation func([]int) int
	nextNecklace  func(int, []int) (bool, error)
	necklaceCount func(int, int) (*big.Int, error)
	braceletCount func(int, int) (*big.Int, error)
	pruferEncode  func(int, []int, []int, []int) error
	pruferDecode  func([]int, []int, []int) error
}

var pure = api{
	rank: combinatorics.Rank, unrank: combinatorics.Unrank, nextPerm: combinatorics.NextPermutation[uint64],
	inverse: combinatorics.Inverse, compose: combinatorics.Compose, inversions: combinatorics.Inversions,
	isEven: combinatorics.IsEven, cycleType: combinatorics.CycleType, order: combinatorics.Order,
	combRank: combinatorics.CombinationRank, combUnrank: combinatorics.CombinationUnrank,
	nextComb: combinatorics.NextCombination, grayEncode: combinatorics.GrayEncode,
	grayDecode: combinatorics.GrayDecode, spRank: combinatorics.SetPartitionRank,
	spUnrank: combinatorics.SetPartitionUnrank, nextSP: combinatorics.NextSetPartition,
	nextIntPart: combinatorics.NextIntegerPartition, leastRotation: combinatorics.LeastRotation,
	nextNecklace: combinatorics.NextNecklace, necklaceCount: combinatorics.NecklaceCount,
	braceletCount: combinatorics.BraceletCount, pruferEncode: combinatorics.PruferEncode,
	pruferDecode: combinatorics.PruferDecode,
}

var viaC = api{
	rank: Rank, unrank: Unrank, nextPerm: NextPermutation,
	inverse: Inverse, compose: Compose, inversions: Inversions,
	isEven: IsEven, cycleType: CycleType, order: Order,
	combRank: CombinationRank, combUnrank: CombinationUnrank,
	nextComb: NextCombination, grayEncode: GrayEncode,
	grayDecode: GrayDecode, spRank: SetPartitionRank,
	spUnrank: SetPartitionUnrank, nextSP: NextSetPartition,
	nextIntPart: NextIntegerPartition, leastRotation: LeastRotation,
	nextNecklace: NextNecklace, necklaceCount: NecklaceCount,
	braceletCount: BraceletCount, pruferEncode: PruferEncode,
	pruferDecode: PruferDecode,
}

// The helpers below are short copies of the helpers of go/replay_test.go, which
// a test package cannot import.

type row struct {
	args    []string
	errKind string
	value   string
}

var (
	tableOnce sync.Once
	table     *fixture.Table
	tableErr  error
)

func fixtureRows(t testing.TB, function string) []row {
	t.Helper()
	tableOnce.Do(func() { table, tableErr = fixture.Read("../../tests/fixtures/values.tsv") })
	if tableErr != nil {
		t.Fatal(tableErr)
	}
	var found []row
	for _, c := range table.Rows {
		if c[0] == function {
			found = append(found, row{args: strings.Split(c[1], ";"), errKind: c[2], value: c[3]})
		}
	}
	if len(found) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	return found
}

func ints(t testing.TB, text string) []int {
	t.Helper()
	items := []int{}
	for _, s := range strings.Split(text, ",") {
		if s == "" {
			continue
		}
		v, err := strconv.Atoi(s)
		if err != nil {
			t.Fatalf("list %q: %v", text, err)
		}
		items = append(items, v)
	}
	return items
}

func num(t testing.TB, text string) int {
	t.Helper()
	v, err := strconv.Atoi(text)
	if err != nil {
		t.Fatal(err)
	}
	return v
}

func join(v []int) string {
	parts := make([]string, len(v))
	for i, x := range v {
		parts[i] = strconv.Itoa(x)
	}
	return strings.Join(parts, ",")
}

func joinU(v []uint64) string {
	parts := make([]string, len(v))
	for i, x := range v {
		parts[i] = strconv.FormatUint(x, 10)
	}
	return strings.Join(parts, ",")
}

func bigText(v *big.Int, err error) (string, error) {
	if v == nil {
		return "", err
	}
	return v.String(), err
}

func errorKind(err error) string {
	var in *combinatorics.InvalidInputError
	var le *combinatorics.LengthError
	var oe *combinatorics.OverflowError
	switch {
	case errors.As(err, &in):
		return "invalid_input:" + in.Name
	case errors.As(err, &le):
		return "length:" + le.Name
	case errors.As(err, &oe):
		return "overflow:" + oe.Function
	case err != nil:
		return "other"
	}
	return ""
}

// cases maps a fixture function to the code that runs one row on one api.
var cases = map[string]func(t testing.TB, a api, args []string) (string, error){
	"permutation_rank": func(t testing.TB, a api, g []string) (string, error) { return bigText(a.rank(ints(t, g[0]))) },
	"inverse": func(t testing.TB, a api, g []string) (string, error) {
		p := ints(t, g[0])
		out := make([]int, len(p))
		err := a.inverse(p, out)
		return join(out), err
	},
	"compose": func(t testing.TB, a api, g []string) (string, error) {
		p := ints(t, g[0])
		out := make([]int, len(p))
		err := a.compose(p, ints(t, g[1]), out)
		return join(out), err
	},
	"inversions": func(t testing.TB, a api, g []string) (string, error) {
		v, err := a.inversions(ints(t, g[0]))
		return strconv.FormatUint(v, 10), err
	},
	"order": func(t testing.TB, a api, g []string) (string, error) { return bigText(a.order(ints(t, g[0]))) },
	"cycle_type": func(t testing.TB, a api, g []string) (string, error) {
		p := ints(t, g[0])
		out := make([]int, len(p))
		n, err := a.cycleType(p, out)
		return join(out[:n]), err
	},
	"combination_rank": func(t testing.TB, a api, g []string) (string, error) {
		return bigText(a.combRank(num(t, g[0]), ints(t, g[1])))
	},
	"gray_encode": func(t testing.TB, a api, g []string) (string, error) {
		v, err := strconv.ParseUint(g[0], 10, 64)
		if err != nil {
			t.Fatal(err)
		}
		return strconv.FormatUint(a.grayEncode(v), 10), nil
	},
	"set_partition_rank": func(t testing.TB, a api, g []string) (string, error) { return bigText(a.spRank(ints(t, g[0]))) },
	"necklace_count": func(t testing.TB, a api, g []string) (string, error) {
		return bigText(a.necklaceCount(num(t, g[0]), num(t, g[1])))
	},
	"bracelet_count": func(t testing.TB, a api, g []string) (string, error) {
		return bigText(a.braceletCount(num(t, g[0]), num(t, g[1])))
	},
	"least_rotation": func(t testing.TB, a api, g []string) (string, error) {
		return strconv.Itoa(a.leastRotation(ints(t, g[0]))), nil
	},
	"necklaces": func(t testing.TB, a api, g []string) (string, error) {
		items, k := make([]int, num(t, g[0])), num(t, g[1])
		var seen []string
		for {
			seen = append(seen, join(items))
			ok, err := a.nextNecklace(k, items)
			if err != nil || !ok {
				return strings.Join(seen, "|"), err
			}
		}
	},
	"integer_partitions": func(t testing.TB, a api, g []string) (string, error) {
		n := num(t, g[0])
		parts, length := make([]int, n), 1
		parts[0] = n
		var seen []string
		for {
			seen = append(seen, join(parts[:length]))
			l, ok, err := a.nextIntPart(parts, length)
			if err != nil || !ok {
				return strings.Join(seen, "|"), err
			}
			length = l
		}
	},
	"next_permutation": func(t testing.TB, a api, g []string) (string, error) {
		items := make([]uint64, 0, len(g[0]))
		for _, v := range ints(t, g[0]) {
			items = append(items, uint64(v))
		}
		var seen []string
		for {
			seen = append(seen, joinU(items))
			if !a.nextPerm(items) {
				return strings.Join(seen, "|"), nil
			}
		}
	},
	"prufer_encode": func(t testing.TB, a api, g []string) (string, error) {
		n := num(t, g[0])
		out := make([]int, max(n-2, 0))
		err := a.pruferEncode(n, ints(t, g[1]), make([]int, max(n, 0)), out)
		return join(out), err
	},
}

// TestAgreementOnFixtureRows runs each row of each wrapped function on the pure
// Go package and on the cgo package. Both must give the fixture value or the
// fixture error kind, and each other's text and error kind.
func TestAgreementOnFixtureRows(t *testing.T) {
	equal, total := 0, 0
	for function, run := range cases {
		for i, r := range fixtureRows(t, function) {
			total++
			gv, ge := run(t, pure, r.args)
			cv, ce := run(t, viaC, r.args)
			if errorKind(ge) != errorKind(ce) || errorKind(ge) != r.errKind {
				t.Errorf("%s row %d %v: pure error %q, cgo error %q, want %q", function, i, r.args, errorKind(ge), errorKind(ce), r.errKind)
				continue
			}
			if r.errKind != "" {
				equal++
				continue
			}
			if gv != r.value || cv != r.value {
				t.Errorf("%s row %d %v: pure %s, cgo %s, want %s", function, i, r.args, gv, cv, r.value)
				continue
			}
			equal++
		}
	}
	t.Logf("rows %d, rows with equal bits %d", total, equal)
}

// TestAgreementOnDerivedInputs covers the functions that the fixture has no
// row for, with inputs taken from the rows of related functions.
func TestAgreementOnDerivedInputs(t *testing.T) {
	check := func(what string, g, c any, ge, ce error) {
		t.Helper()
		if errorKind(ge) != errorKind(ce) || strings.Compare(sprint(g), sprint(c)) != 0 {
			t.Errorf("%s: pure %v (%v), cgo %v (%v)", what, g, ge, c, ce)
		}
	}
	derivedPermutation(t, check)
	derivedCombination(t, check)
	derivedPartitionGrayTree(t, check)
}

type checker func(what string, g, c any, ge, ce error)

func derivedPermutation(t *testing.T, check checker) {
	t.Helper()
	for _, r := range fixtureRows(t, "permutation_rank") {
		p := ints(t, r.args[0])
		gv, ce := pure.isEven(p)
		cv, cce := viaC.isEven(p)
		check("is_even", gv, cv, ce, cce)
		if r.errKind != "" {
			continue
		}
		rank, ok := new(big.Int).SetString(r.value, 10)
		if !ok {
			t.Fatalf("value %q", r.value)
		}
		a, b := make([]int, len(p)), make([]int, len(p))
		ea, eb := pure.unrank(rank, a), viaC.unrank(rank, b)
		check("unrank", a, b, ea, eb)
	}
}

func derivedCombination(t *testing.T, check checker) {
	t.Helper()
	for _, r := range fixtureRows(t, "combination_rank") {
		if r.errKind != "" {
			continue
		}
		n, items := num(t, r.args[0]), ints(t, r.args[1])
		rank, _ := new(big.Int).SetString(r.value, 10)
		a, b := make([]int, len(items)), make([]int, len(items))
		ea, eb := pure.combUnrank(n, rank, a), viaC.combUnrank(n, rank, b)
		check("combination_unrank", a, b, ea, eb)
		a, b = append([]int{}, items...), append([]int{}, items...)
		check("next_combination", pure.nextComb(n, a), viaC.nextComb(n, b), nil, nil)
		check("next_combination items", a, b, nil, nil)
	}
}

func derivedPartitionGrayTree(t *testing.T, check checker) {
	t.Helper()
	for _, r := range fixtureRows(t, "set_partition_rank") {
		if r.errKind != "" {
			continue
		}
		g := ints(t, r.args[0])
		rank, _ := new(big.Int).SetString(r.value, 10)
		a, b := make([]int, len(g)), make([]int, len(g))
		ea, eb := pure.spUnrank(rank, a), viaC.spUnrank(rank, b)
		check("set_partition_unrank", a, b, ea, eb)
		a, b = append([]int{}, g...), append([]int{}, g...)
		check("next_set_partition", pure.nextSP(a), viaC.nextSP(b), nil, nil)
		check("next_set_partition items", a, b, nil, nil)
	}
	for _, r := range fixtureRows(t, "gray_encode") {
		v, _ := strconv.ParseUint(r.args[0], 10, 64)
		check("gray_decode", pure.grayDecode(v), viaC.grayDecode(v), nil, nil)
	}
	for _, r := range fixtureRows(t, "prufer_encode") {
		if r.errKind != "" {
			continue
		}
		code := ints(t, r.value)
		a, b := make([]int, 2*(len(code)+1)), make([]int, 2*(len(code)+1))
		ea := pure.pruferDecode(code, make([]int, len(code)+2), a)
		eb := viaC.pruferDecode(code, make([]int, len(code)+2), b)
		check("prufer_decode", a, b, ea, eb)
	}
}

func sprint(v any) string {
	switch x := v.(type) {
	case []int:
		return join(x)
	case bool:
		return strconv.FormatBool(x)
	case uint64:
		return strconv.FormatUint(x, 10)
	}
	return ""
}

// TestErrorTypesAndNames checks that an invalid input gives the same error type
// and input name as package combinatorics, and that a length error has its name.
func TestErrorTypesAndNames(t *testing.T) {
	bad := []int{0, 0, 2}
	_, e1 := pure.rank(bad)
	_, e2 := viaC.rank(bad)
	var a, b *combinatorics.InvalidInputError
	if !errors.As(e1, &a) || !errors.As(e2, &b) || a.Name != b.Name || b.Reason == "" {
		t.Fatalf("pure %v, cgo %v", e1, e2)
	}
	if !errors.Is(e2, combinatorics.ErrInvalidInput) {
		t.Fatalf("cgo error is not ErrInvalidInput: %v", e2)
	}
	good := []int{1, 0, 2}
	e1, e2 = pure.inverse(good, make([]int, 1)), viaC.inverse(good, make([]int, 1))
	var la, lb *combinatorics.LengthError
	if !errors.As(e1, &la) || !errors.As(e2, &lb) || la.Name != lb.Name {
		t.Fatalf("pure %v, cgo %v", e1, e2)
	}
	if err := viaC.unrank(big.NewInt(-1), make([]int, 3)); errorKind(err) != "invalid_input:rank" {
		t.Fatalf("negative rank: %v", err)
	}
}

// TestConcurrentCalls runs 8 goroutines with different valid and invalid inputs.
// Each call must give the value or the error of its own input.
func TestConcurrentCalls(t *testing.T) {
	var wg sync.WaitGroup
	for g := 0; g < 8; g++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for i := 0; i < 300; i++ {
				n := 3 + (g+i)%8
				p := make([]int, n)
				for j := range p {
					p[j] = (j + g + 1) % n
				}
				if g%2 == 1 {
					p[0] = p[n-1] // not a permutation
				}
				want, werr := pure.rank(p)
				got, gerr := viaC.rank(p)
				if errorKind(werr) != errorKind(gerr) || (werr == nil && want.Cmp(got) != 0) {
					t.Errorf("goroutine %d call %d: cgo %v (%v), pure %v (%v)", g, i, got, gerr, want, werr)
					return
				}
				if g%2 == 1 && errorKind(gerr) != "invalid_input:permutation" && errorKind(gerr) != "invalid_input:p" {
					t.Errorf("goroutine %d: invalid input gave %v", g, gerr)
					return
				}
			}
		}()
	}
	wg.Wait()
}

func firstGoodRow(b *testing.B, function string) row {
	b.Helper()
	for _, r := range fixtureRows(b, function) {
		if r.errKind == "" {
			return r
		}
	}
	b.Fatalf("no good row for %s", function)
	return row{}
}

func benchInverse(b *testing.B, f func([]int, []int) error) {
	p := ints(b, firstGoodRow(b, "inverse").args[0])
	out := make([]int, len(p))
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if err := f(p, out); err != nil {
			b.Fatal(err)
		}
	}
}

func benchSetPartitionRank(b *testing.B, f func([]int) (*big.Int, error)) {
	g := ints(b, firstGoodRow(b, "set_partition_rank").args[0])
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		if _, err := f(g); err != nil {
			b.Fatal(err)
		}
	}
}

func BenchmarkInverseGo(b *testing.B)           { benchInverse(b, pure.inverse) }
func BenchmarkInverseCgo(b *testing.B)          { benchInverse(b, viaC.inverse) }
func BenchmarkSetPartitionRankGo(b *testing.B)  { benchSetPartitionRank(b, pure.spRank) }
func BenchmarkSetPartitionRankCgo(b *testing.B) { benchSetPartitionRank(b, viaC.spRank) }
