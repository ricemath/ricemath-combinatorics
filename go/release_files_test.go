package combinatorics

import (
	"io/fs"
	"os"
	"strings"
	"testing"
)

// TestLicenceFilesEqualTheRoot wants the three licence files of go/ equal to the files of the root.
func TestLicenceFilesEqualTheRoot(t *testing.T) {
	for _, name := range []string{"LICENSE-MIT", "LICENSE-APACHE", "NOTICE"} {
		root, err := fs.ReadFile(os.DirFS(".."), name)
		if err != nil {
			t.Fatal(err)
		}
		here, err := fs.ReadFile(os.DirFS("."), name)
		if err != nil {
			t.Fatal(err)
		}
		if string(root) != string(here) {
			t.Errorf("go/%s differs from %s", name, name)
		}
	}
}

// TestModulePath wants the module path that pkg.go.dev reads.
func TestModulePath(t *testing.T) {
	data, err := fs.ReadFile(os.DirFS("."), "go.mod")
	if err != nil {
		t.Fatal(err)
	}
	if !strings.HasPrefix(string(data), "module ricemath.com/combinatorics\n") {
		t.Errorf("unexpected go.mod: %q", data)
	}
}

// TestGoDocumentsExist wants the changelog and the install page.
func TestGoDocumentsExist(t *testing.T) {
	for _, name := range []string{"CHANGELOG.md", "INSTALL.md"} {
		if _, err := os.Stat(name); err != nil {
			t.Error(err)
		}
	}
}
