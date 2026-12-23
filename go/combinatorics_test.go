package combinatorics

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"testing"

	"github.com/ricemath/ricemath-combinatorics/go/internal/fixture"
)

func TestVersionMatchesCargo(t *testing.T) {
	b, err := os.ReadFile("../Cargo.toml")
	if err != nil {
		t.Fatal(err)
	}
	m := regexp.MustCompile(`(?m)^version\s*=\s*"([^"]+)"`).FindSubmatch(b)
	if m == nil || string(m[1]) != Version {
		t.Fatalf("Version %q does not match Cargo.toml", Version)
	}
}

func TestErrors(t *testing.T) {
	sentinels := []error{ErrInvalidInput, ErrLength, ErrOverflow, ErrWrite}
	cases := []struct {
		err  error
		own  error
		text string
	}{
		{&InvalidInputError{Name: "n", Reason: "must be positive"}, ErrInvalidInput, "n: must be positive"},
		{&LengthError{Name: "out", Expected: 4, Found: 2}, ErrLength, "out: length 2, expected 4"},
		{&OverflowError{Function: "factorial"}, ErrOverflow, "factorial: the value does not fit"},
		{&WriteError{}, ErrWrite, "the writer reported an error"},
	}
	for _, c := range cases {
		wrapped := fmt.Errorf("wrap: %w", c.err)
		for _, s := range sentinels {
			if got := errors.Is(wrapped, s); got != errors.Is(c.own, s) {
				t.Errorf("%T: errors.Is(%v) = %v", c.err, s, got)
			}
		}
		if c.err.Error() != c.text {
			t.Errorf("text %q, want %q", c.err.Error(), c.text)
		}
	}
	w := fmt.Errorf("wrap: %w", &InvalidInputError{Name: "n", Reason: "r"})
	var ie *InvalidInputError
	if !errors.As(w, &ie) || ie.Name != "n" || ie.Reason != "r" {
		t.Error("errors.As InvalidInputError")
	}
	var le *LengthError
	if !errors.As(fmt.Errorf("%w", &LengthError{"a", 3, 1}), &le) || le.Expected != 3 || le.Found != 1 {
		t.Error("errors.As LengthError")
	}
	var oe *OverflowError
	if !errors.As(fmt.Errorf("%w", &OverflowError{"f"}), &oe) || oe.Function != "f" {
		t.Error("errors.As OverflowError")
	}
	var we *WriteError
	if !errors.As(fmt.Errorf("%w", &WriteError{}), &we) {
		t.Error("errors.As WriteError")
	}
}

func TestFixtureReader(t *testing.T) {
	tb, err := fixture.Read("../tests/fixtures/values.tsv")
	if err != nil {
		t.Fatal(err)
	}
	if len(tb.Rows) != 1278 {
		t.Fatalf("rows %d, want 1278", len(tb.Rows))
	}
	want := []string{"function", "args", "error", "value", "scale"}
	if fmt.Sprint(tb.Columns) != fmt.Sprint(want) || tb.Col("value") != 3 || tb.Col("zz") != -1 {
		t.Fatalf("columns %v", tb.Columns)
	}
	files, err := filepath.Glob("../tests/fixtures/*.tsv")
	if err != nil || len(files) == 0 {
		t.Fatal("no fixtures", err)
	}
	for _, f := range files {
		tb, err := fixture.Read(f)
		if err != nil {
			t.Fatalf("%s: %v", f, err)
		}
		if len(tb.Columns) == 0 {
			t.Errorf("%s: no columns", f)
		}
	}
}

func TestFixtureRefusesShortRow(t *testing.T) {
	p := filepath.Join(t.TempDir(), "bad.tsv")
	if err := os.WriteFile(p, []byte("# c\na\tb\n1\t2\n3\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if _, err := fixture.Read(p); err == nil {
		t.Fatal("expected an error")
	}
}

func TestFixtureFloats(t *testing.T) {
	for s, want := range map[string]bool{"-": false, "1.5": true, "nan": true, "inf": true, "-inf": true} {
		if _, ok, err := fixture.Float(s); err != nil || ok != want {
			t.Errorf("Float(%q): ok %v err %v", s, ok, err)
		}
	}
	if v, err := fixture.Floats("1;2;3", ";"); err != nil || len(v) != 3 {
		t.Error("Floats list")
	}
	if v, err := fixture.Floats("-", ";"); err != nil || len(v) != 0 {
		t.Error("Floats dash")
	}
}
