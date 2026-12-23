package combinatorics

import (
	"errors"
	"fmt"
	"math"
	"math/big"
	"strconv"
	"strings"
	"sync"
	"testing"

	"github.com/ricemath/ricemath-combinatorics/go/internal/fixture"
)

// This file ports tests/common/mod.rs. The Rust helpers hold no tolerance: a
// value must equal the fixture. The same rule holds here for every shape.

// row is one row of tests/fixtures/values.tsv.
type row struct {
	// args are the arguments, split at ";".
	args []string
	// errKind is empty, or the kind of the error ("kind:name").
	errKind string
	// value is the expected value.
	value string
	// scale is the size for an error limit, or empty.
	scale string
}

// report is the result of one replay.
type report struct {
	Function  string
	Rows      int
	ErrorRows int
	Worst     float64
	Failures  []string
}

var (
	tableOnce sync.Once
	table     *fixture.Table
	tableErr  error
)

// fixtureRows gives the rows of one function. It fails the test when the
// function has no row, or a row breaks the rules of the file.
func fixtureRows(t *testing.T, function string) []row {
	t.Helper()
	tableOnce.Do(func() { table, tableErr = fixture.Read("../tests/fixtures/values.tsv") })
	if tableErr != nil {
		t.Fatal(tableErr)
	}
	var found []row
	for _, c := range table.Rows {
		if c[0] == function {
			found = append(found, row{args: strings.Split(c[1], ";"), errKind: c[2], value: c[3], scale: c[4]})
		}
	}
	if len(found) == 0 {
		t.Fatalf("no fixture rows for %s", function)
	}
	for _, r := range found {
		whole := len(r.args) > 0 && (r.errKind == "" || r.value == "")
		if !whole || strings.Contains(r.scale, ";") {
			t.Fatalf("%s: row breaks the rules of the file: %+v", function, r)
		}
	}
	return found
}

// list gives the items of a list with commas. Empty items are skipped.
func list[T int | uint64](t *testing.T, text string) []T {
	t.Helper()
	var items []T
	for _, s := range strings.Split(text, ",") {
		if s == "" {
			continue
		}
		v, err := strconv.ParseUint(s, 10, 64)
		if err != nil {
			t.Fatalf("list %q: %v", text, err)
		}
		items = append(items, T(v))
	}
	return items
}

// errorKind names an error as "kind:name" for the comparison with a row.
func errorKind(err error) string {
	var in *InvalidInputError
	var le *LengthError
	var oe *OverflowError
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

// replay runs apply on each row of function and collects every failure. The
// function apply gives a text for the value and an error. Errors are compared by
// kind and input name. The report is logged and all failures go in one
// t.Errorf that starts with "failed rows".
func replay(t *testing.T, function string, apply func(r row) (string, error)) report {
	t.Helper()
	rep := report{Function: function}
	for i, r := range fixtureRows(t, function) {
		rep.Rows++
		got, err := apply(r)
		switch {
		case r.errKind != "":
			rep.ErrorRows++
			if k := errorKind(err); k != r.errKind {
				rep.Failures = append(rep.Failures, fmt.Sprintf("row %d %v: error %q, want %q", i, r.args, k, r.errKind))
			}
		case err != nil:
			rep.Failures = append(rep.Failures, fmt.Sprintf("row %d %v: unexpected error %v", i, r.args, err))
		case got != r.value:
			rep.Failures = append(rep.Failures, fmt.Sprintf("row %d %v: got %s, want %s", i, r.args, got, r.value))
		}
	}
	finish(t, &rep)
	return rep
}

// message is the text of the one failure report. It starts with "failed rows".
func (rep *report) message() string {
	return fmt.Sprintf("failed rows %d of %d in %s:\n%s", len(rep.Failures), rep.Rows, rep.Function,
		strings.Join(rep.Failures, "\n"))
}

func finish(t *testing.T, rep *report) {
	t.Helper()
	t.Logf("replay %s: rows %d, error rows %d, worst error %g, failures %d",
		rep.Function, rep.Rows, rep.ErrorRows, rep.Worst, len(rep.Failures))
	if len(rep.Failures) > 0 {
		t.Error(rep.message())
	}
}

// relativeError is |got - want| / max(|want|, 1), the same shape for every
// float row. It is +Inf when one side is NaN and the other is not.
func relativeError(got, want float64) float64 {
	if math.IsNaN(got) || math.IsNaN(want) {
		if math.IsNaN(got) && math.IsNaN(want) {
			return 0
		}
		return math.Inf(1)
	}
	if got == want {
		return 0
	}
	return math.Abs(got-want) / math.Max(math.Abs(want), 1)
}

// replayFloat replays a function of float arguments. A value must equal the
// fixture; the worst relative error is reported.
func replayFloat(t *testing.T, function string, f func(args []float64) (float64, error)) report {
	t.Helper()
	rep := collectFloat(t, function, f)
	finish(t, &rep)
	return rep
}

// collectFloat is replayFloat without the final report.
func collectFloat(t *testing.T, function string, f func(args []float64) (float64, error)) report {
	t.Helper()
	rep := report{Function: function}
	for i, r := range fixtureRows(t, function) {
		rep.Rows++
		args := make([]float64, 0, len(r.args))
		for _, a := range r.args {
			v, err := strconv.ParseFloat(a, 64)
			if err != nil {
				t.Fatalf("row %d: %v", i, err)
			}
			args = append(args, v)
		}
		got, err := f(args)
		if r.errKind != "" {
			rep.ErrorRows++
			if k := errorKind(err); k != r.errKind {
				rep.Failures = append(rep.Failures, fmt.Sprintf("row %d %v: error %q, want %q", i, r.args, k, r.errKind))
			}
			continue
		}
		want, perr := strconv.ParseFloat(r.value, 64)
		if perr != nil {
			t.Fatalf("row %d: %v", i, perr)
		}
		e := relativeError(got, want)
		rep.Worst = math.Max(rep.Worst, e)
		if err != nil || e != 0 {
			rep.Failures = append(rep.Failures, fmt.Sprintf("row %d %v: got %v (%v), want %v", i, r.args, got, err, want))
		}
	}
	return rep
}

// replayInts replays a function of one integer list argument whose value is a
// big integer.
func replayInts(t *testing.T, function string, f func(p []int) (*big.Int, error)) report {
	t.Helper()
	return replay(t, function, func(r row) (string, error) {
		v, err := f(list[int](t, r.args[0]))
		return bigText(v), err
	})
}

// replayIntArgs replays a function of integer arguments with a big integer value.
func replayIntArgs(t *testing.T, function string, f func(args []int) (*big.Int, error)) report {
	t.Helper()
	return replay(t, function, func(r row) (string, error) {
		args := make([]int, 0, len(r.args))
		for _, a := range r.args {
			v, err := strconv.Atoi(a)
			if err != nil {
				t.Fatalf("%s: %v", function, err)
			}
			args = append(args, v)
		}
		v, err := f(args)
		return bigText(v), err
	})
}

func bigText(v *big.Int) string {
	if v == nil {
		return ""
	}
	return v.String()
}

// TestReplayRejectsChangedValue tries that the replay fails when a function
// returns o * (1 + 1e-6) for a row, and that the message starts with "failed rows".
func TestReplayRejectsChangedValue(t *testing.T) {
	want := map[float64]float64{}
	for _, r := range fixtureRows(t, "gray_encode") {
		a, err := strconv.ParseFloat(r.args[0], 64)
		if err != nil {
			t.Fatal(err)
		}
		v, err := strconv.ParseFloat(r.value, 64)
		if err != nil {
			t.Fatal(err)
		}
		want[a] = v
	}
	same := collectFloat(t, "gray_encode", func(args []float64) (float64, error) { return want[args[0]], nil })
	if len(same.Failures) != 0 || same.Rows == 0 || same.Worst != 0 {
		t.Fatalf("an exact value must pass: %q", same.message())
	}
	rep := collectFloat(t, "gray_encode", func(args []float64) (float64, error) {
		return want[args[0]] * (1 + 1e-6), nil
	})
	if len(rep.Failures) == 0 || !strings.HasPrefix(rep.message(), "failed rows") {
		t.Fatalf("a changed value must fail the replay: %q", rep.message())
	}
	if rep.Worst < 1e-7 || rep.Worst > 1e-5 {
		t.Fatalf("worst error %g", rep.Worst)
	}
}

// TestReplayErrorRowsByKindAndName checks the comparison of error rows.
func TestReplayErrorRowsByKindAndName(t *testing.T) {
	cases := map[string]error{
		"invalid_input:p": &InvalidInputError{Name: "p"},
		"length:out":      &LengthError{Name: "out"},
		"overflow:order":  &OverflowError{Function: "order"},
		"":                nil,
	}
	for want, err := range cases {
		if got := errorKind(err); got != want {
			t.Errorf("errorKind %v = %q, want %q", err, got, want)
		}
	}
}
