// Package fixture reads the tab separated fixture files of tests/fixtures.
package fixture

import (
	"bufio"
	"fmt"
	"os"
	"strconv"
	"strings"
)

// Table is a fixture file: column names and rows of text fields.
type Table struct {
	Columns []string
	Rows    [][]string
}

// Read reads a fixture file. Lines that start with # are skipped.
func Read(path string) (*Table, error) {
	f, err := os.Open(path) //nolint:gosec // reason: the path comes from the test code
	if err != nil {
		return nil, err
	}
	defer func() { _ = f.Close() }()
	sc := bufio.NewScanner(f)
	sc.Buffer(make([]byte, 1<<20), 1<<26)
	t := &Table{}
	for n := 1; sc.Scan(); n++ {
		line := strings.TrimRight(sc.Text(), "\r")
		if strings.HasPrefix(line, "#") {
			continue
		}
		fields := strings.Split(line, "\t")
		if t.Columns == nil {
			t.Columns = fields
			continue
		}
		if len(fields) != len(t.Columns) {
			return nil, fmt.Errorf("%s:%d: %d fields, expected %d", path, n, len(fields), len(t.Columns))
		}
		t.Rows = append(t.Rows, fields)
	}
	if err := sc.Err(); err != nil {
		return nil, err
	}
	return t, nil
}

// Col gives the index of a column, or -1 if it is absent.
func (t *Table) Col(name string) int {
	for i, c := range t.Columns {
		if c == name {
			return i
		}
	}
	return -1
}

// Float parses a field. The field - gives ok false.
func Float(field string) (v float64, ok bool, err error) {
	if field == "-" {
		return 0, false, nil
	}
	v, err = strconv.ParseFloat(field, 64)
	if err != nil {
		return 0, false, err
	}
	return v, true, nil
}

// Floats parses a list field split at sep. The field - gives no values.
func Floats(field, sep string) ([]float64, error) {
	if field == "-" {
		return nil, nil
	}
	parts := strings.Split(field, sep)
	out := make([]float64, 0, len(parts))
	for _, p := range parts {
		v, err := strconv.ParseFloat(p, 64)
		if err != nil {
			return nil, err
		}
		out = append(out, v)
	}
	return out, nil
}
