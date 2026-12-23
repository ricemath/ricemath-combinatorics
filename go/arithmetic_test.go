package combinatorics

import (
	"errors"
	"math"
	"math/big"
	"reflect"
	"slices"
	"strconv"
	"testing"
)

func filled(n int) []int {
	out := make([]int, n)
	for i := range out {
		out[i] = math.MaxInt
	}
	return out
}

func identity(n int) []int {
	out := make([]int, n)
	for i := range out {
		out[i] = i
	}
	return out
}

func TestReplayArithmeticFixtures(t *testing.T) {
	replay(t, "inverse", func(r row) (string, error) {
		p := list[int](t, r.args[0])
		out := filled(len(p) + 2)
		if err := Inverse(p, out); err != nil {
			return "", err
		}
		if !slices.Equal(out[len(p):], filled(2)) {
			t.Errorf("inverse %v: the tail of out changed", p)
		}
		return fmtInts(out[:len(p)]), nil
	})
	replay(t, "compose", func(r row) (string, error) {
		p, q := list[int](t, r.args[0]), list[int](t, r.args[1])
		out := filled(len(p) + 2)
		if err := Compose(p, q, out); err != nil {
			return "", err
		}
		if !slices.Equal(out[len(p):], filled(2)) {
			t.Errorf("compose %v: the tail of out changed", p)
		}
		return fmtInts(out[:len(p)]), nil
	})
	replay(t, "cycle_type", func(r row) (string, error) {
		p := list[int](t, r.args[0])
		out := filled(len(p) + 2)
		count, err := CycleType(p, out)
		if err != nil {
			return "", err
		}
		if !slices.Equal(out[count:], filled(len(out)-count)) {
			t.Errorf("cycle_type %v: items after count changed", p)
		}
		return fmtInts(out[:count]), nil
	})
	replay(t, "inversions", func(r row) (string, error) {
		p := list[int](t, r.args[0])
		n, err := Inversions(p)
		if err != nil {
			return "", err
		}
		even, err := IsEven(p)
		if err != nil || even != (n%2 == 0) {
			t.Errorf("is_even %v: %v, %v", p, even, err)
		}
		return strconv.FormatUint(n, 10), nil
	})
	replayInts(t, "order", Order)
}

func fmtInts(v []int) string {
	s := ""
	for i, x := range v {
		if i > 0 {
			s += ","
		}
		s += strconv.Itoa(x)
	}
	return s
}

func TestInverseComposesToIdentityBeyondFixtureSizes(t *testing.T) {
	for _, n := range []int{0, 5, 6, 11, 35, 64, 127} {
		id := identity(n)
		p := identity(n)
		for round := 0; round < max(n, 1); round++ {
			if n > 0 {
				i, j := round%n, (round*17+3)%n
				p[i], p[j] = p[j], p[i]
			}
			inv, out := make([]int, n), make([]int, n)
			mustNil(t, Inverse(p, inv))
			mustNil(t, Compose(p, inv, out))
			assertInts(t, out, id)
			mustNil(t, Compose(inv, p, out))
			assertInts(t, out, id)
			a, _ := Inversions(p)
			b, _ := Inversions(inv)
			if a != b {
				t.Errorf("inversions %d != %d", a, b)
			}
			lengths := make([]int, n)
			count, err := CycleType(p, lengths)
			mustNil(t, err)
			sum := 0
			for i, l := range lengths[:count] {
				sum += l
				if i > 0 && lengths[i-1] < l {
					t.Errorf("cycle lengths not sorted: %v", lengths[:count])
				}
			}
			if sum != n {
				t.Errorf("cycle lengths sum %d, want %d", sum, n)
			}
			even, err := IsEven(p)
			if err != nil || even != ((n-count)%2 == 0) {
				t.Errorf("is_even %v %v", even, err)
			}
			period, err := Order(p)
			mustNil(t, err)
			if period.Sign() <= 0 {
				t.Fatal("order must be positive")
			}
			for _, l := range lengths[:count] {
				if new(big.Int).Mod(period, big.NewInt(int64(l))).Sign() != 0 {
					t.Errorf("order %v is not a multiple of %d", period, l)
				}
			}
		}
	}
}

func mustNil(t *testing.T, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

func assertInts(t *testing.T, got, want []int) {
	t.Helper()
	if !slices.Equal(got, want) {
		t.Errorf("got %v, want %v", got, want)
	}
}

// assertArgument checks that err names the argument expected.
func assertArgument(t *testing.T, err error, expected string) {
	t.Helper()
	var in *InvalidInputError
	var le *LengthError
	switch {
	case errors.As(err, &in):
		if in.Name != expected || in.Reason == "" {
			t.Errorf("invalid input %q (%q), want %q", in.Name, in.Reason, expected)
		}
	case errors.As(err, &le):
		if le.Name != expected {
			t.Errorf("length error %q, want %q", le.Name, expected)
		}
	default:
		t.Errorf("unexpected error: %v, want argument %q", err, expected)
	}
}

func isPermutation(p []int) bool {
	for i, v := range p {
		if v < 0 || v >= len(p) || slices.Contains(p[:i], v) {
			return false
		}
	}
	return true
}

func TestInvalidInputsNameArgumentsAndPreserveOutput(t *testing.T) {
	for n := 1; n <= 4; n++ {
		choices := n + 2
		total := 1
		for range n {
			total *= choices
		}
		for code := 0; code < total; code++ {
			c := code
			p := make([]int, n)
			for i := range p {
				value := c % choices
				c /= choices
				if value == choices-1 {
					value = math.MaxInt
				}
				p[i] = value
			}
			out := filled(n)
			id := identity(n)
			if isPermutation(p) {
				mustNil(t, Inverse(p, out))
				mustNil(t, Compose(p, p, out))
				_, err := CycleType(p, out)
				mustNil(t, err)
				_, err = Inversions(p)
				mustNil(t, err)
				_, err = IsEven(p)
				mustNil(t, err)
				_, err = Order(p)
				mustNil(t, err)
				continue
			}
			assertArgument(t, Inverse(p, out), "p")
			assertArgument(t, Compose(p, id, out), "p")
			assertArgument(t, Compose(id, p, out), "q")
			_, err := CycleType(p, out)
			assertArgument(t, err, "p")
			_, err = Inversions(p)
			assertArgument(t, err, "p")
			_, err = IsEven(p)
			assertArgument(t, err, "p")
			_, err = Order(p)
			assertArgument(t, err, "p")
			assertInts(t, out, filled(n))
		}
	}
}

func TestShortBuffersAndMismatchedPermutations(t *testing.T) {
	p := []int{1, 2, 0}
	for length := 0; length < len(p); length++ {
		out := filled(length)
		assertArgument(t, Inverse(p, out), "out")
		assertArgument(t, Compose(p, p, out), "out")
		assertInts(t, out, filled(length))
	}
	out := filled(3)
	assertArgument(t, Compose(p, []int{0, 1}, out), "q")
	assertArgument(t, Compose([]int{0, 1}, p, out), "q")
	assertInts(t, out, filled(3))
	_, err := CycleType([]int{0, 1, 2}, out[:2])
	assertArgument(t, err, "out")
	assertInts(t, out, filled(3))
	count, err := CycleType(p, out[:1])
	if count != 1 || err != nil {
		t.Fatalf("cycle_type: %d %v", count, err)
	}
	assertInts(t, out, []int{3, math.MaxInt, math.MaxInt})
	if c, err := CycleType(nil, nil); c != 0 || err != nil {
		t.Errorf("cycle_type empty: %d %v", c, err)
	}
	mustNil(t, Inverse(nil, nil))
	mustNil(t, Compose(nil, nil, nil))
	if n, err := Inversions(nil); n != 0 || err != nil {
		t.Errorf("inversions empty: %d %v", n, err)
	}
	if e, err := IsEven(nil); !e || err != nil {
		t.Errorf("is_even empty: %v %v", e, err)
	}
	if o, err := Order(nil); err != nil || o.Cmp(big.NewInt(1)) != 0 {
		t.Errorf("order empty: %v %v", o, err)
	}
}

func isPrime(n int) bool {
	for d := 2; d < n; d++ {
		if n%d == 0 {
			return false
		}
	}
	return n >= 2
}

func TestOrderChecksOverflowOfCoprimeCycleLengths(t *testing.T) {
	var p []int
	expected := big.NewInt(1)
	for length := 2; length <= 131; length++ {
		if !isPrime(length) {
			continue
		}
		start := len(p)
		for i := range length {
			p = append(p, start+(i+1)%length)
		}
		expected.Mul(expected, big.NewInt(int64(length)))
		got, err := Order(p)
		if expected.BitLen() > 128 {
			var oe *OverflowError
			if !errors.As(err, &oe) || oe.Function != "order" {
				t.Fatalf("order: %v, want overflow", err)
			}
			return
		}
		if err != nil || got.Cmp(expected) != 0 {
			t.Fatalf("order %v %v, want %v", got, err, expected)
		}
	}
	t.Fatal("test did not reach overflow")
}

func TestInverseDoesNotMutateInput(t *testing.T) {
	p := []int{2, 0, 1}
	out := make([]int, 3)
	mustNil(t, Inverse(p, out))
	if !reflect.DeepEqual(p, []int{2, 0, 1}) || !reflect.DeepEqual(out, []int{1, 2, 0}) {
		t.Errorf("p %v out %v", p, out)
	}
}
