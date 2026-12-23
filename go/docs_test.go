package combinatorics

import (
	"io/fs"
	"os"
	"strings"
	"testing"
)

const expectedMarker = "<!-- expected output of go/example_test.go -->"

func readText(t *testing.T, path string) []string {
	t.Helper()
	data, err := fs.ReadFile(os.DirFS(".."), path)
	if err != nil {
		t.Fatal(err)
	}
	return strings.Split(string(data), "\n")
}

// fenced returns the text of every fenced block with the given language.
func fenced(lines []string, lang string) []string {
	var blocks []string
	cur := make([]string, 0, 16)
	in := false
	for _, l := range lines {
		switch {
		case !in && l == "```"+lang:
			in, cur = true, cur[:0]
		case in && l == "```":
			in = false
			blocks = append(blocks, strings.Join(cur, "\n"))
		case in:
			cur = append(cur, l)
		}
	}
	return blocks
}

// TestDocsGoHoldsTheExample keeps docs/go.md equal to go/example_test.go.
func TestDocsGoHoldsTheExample(t *testing.T) {
	doc := readText(t, "docs/go.md")
	src := readText(t, "go/example_test.go")
	goBlocks := strings.Join(fenced(doc, "go"), "\n")

	var parts []string
	cur := make([]string, 0, 16)
	marked := false
	for _, l := range src {
		trim := strings.TrimSpace(l)
		switch {
		case trim == "// docs:start":
			marked, cur = true, cur[:0]
		case trim == "// docs:end":
			marked = false
			parts = append(parts, strings.Join(cur, "\n"))
		case marked:
			cur = append(cur, strings.TrimPrefix(l, "\t"))
		}
	}
	if len(parts) != 2 {
		t.Fatalf("found %d marked parts, want 2", len(parts))
	}
	for _, p := range parts {
		if !strings.Contains(goBlocks, p) {
			t.Errorf("docs/go.md has no go block with this code:\n%s", p)
		}
	}

	// Only the marked examples (ExampleInverse and Example_errors) print here.
	want := []string{
		"inverse of [0] is [0]",
		"is invalid input: true", "name: p", "text: p: must hold each of 0..n one time",
	}
	var text []string
	for i, l := range doc {
		if l == expectedMarker {
			text = fenced(doc[i+1:], "text")
			break
		}
	}
	if len(text) == 0 {
		t.Fatal("docs/go.md has no text block after the marker line")
	}
	got := strings.Split(text[0], "\n")
	for i := range max(len(got), len(want)) {
		var g, w string
		if i < len(got) {
			g = got[i]
		}
		if i < len(want) {
			w = want[i]
		}
		if g != w {
			t.Errorf("output line %d: docs/go.md has %q, example has %q", i+1, g, w)
		}
	}
}

// TestDocsGoNamesEveryFunction checks that docs/go.md names the 24 functions.
func TestDocsGoNamesEveryFunction(t *testing.T) {
	doc := strings.Join(readText(t, "docs/go.md"), "\n")
	names := []string{
		"Inverse", "Compose", "Inversions", "IsEven", "CycleType", "Order",
		"CombinationRank", "CombinationUnrank", "NextCombination",
		"GrayEncode", "GrayDecode", "LeastRotation", "NextNecklace",
		"NecklaceCount", "BraceletCount", "SetPartitionRank", "SetPartitionUnrank",
		"NextSetPartition", "NextIntegerPartition", "Rank", "Unrank",
		"NextPermutation", "PruferEncode", "PruferDecode",
	}
	if len(names) != 24 {
		t.Fatalf("%d names", len(names))
	}
	for _, n := range names {
		if !strings.Contains(doc, "`"+n+"`") {
			t.Errorf("docs/go.md does not name %s", n)
		}
	}
}
