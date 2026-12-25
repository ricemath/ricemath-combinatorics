"""Tests of tools/bibliography.py on a small sample repository: python3 -I tests/bibliography/test_bibliography.py."""

import contextlib
import importlib.util
import io
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent.parent / "tools" / "bibliography.py"
SPEC = importlib.util.spec_from_file_location("bibliography", TOOL)
assert SPEC is not None and SPEC.loader is not None
BIB = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BIB)

WORKS = '[w1]\nkind = "paper"\nauthors = ["A, B."]\ntitle = "T"\nyear = 1999\nchecked = "no"\n'
FUNCS = (
    '["f"]\nkind = "algorithm"\nmethod = "docs/methods/m.md#f"\n'
    'refs = [{ work = "w1", locator = "p. 1", read = "direct", role = "formula" }]\n'
)
SRC = "/// Doc.\npub fn f(x: u8) -> u8 {\n    x\n}\n"


def build(root: Path, over: dict[str, str]) -> None:
    """Write the sample repository; a keyword replaces the text of one file."""
    files = {
        "src/m.rs": SRC,
        "docs/bibliography/works.toml": WORKS,
        "docs/bibliography/functions.toml": FUNCS,
        "docs/methods/m.md": "# Methods\n\n## f\n\nText.\n",
        "docs/missing-citations.txt": "",
        "docs/bibliography/first-gaps.txt": "",
        "spec/f.yaml": 'name: f\ncitations:\n  - source: "S"\n    locator: "missing"\n    read: none\n',
    }
    files.update(over)
    for rel, text in files.items():
        path = root / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)


def run(root: Path, flag: str) -> tuple[int, str]:
    """Run the tool; return the exit code and what it printed on stderr."""
    err = io.StringIO()
    with contextlib.redirect_stderr(err):
        code = BIB.main([flag, "--root", str(root)])
    return code, err.getvalue()


class Sample(unittest.TestCase):
    """Each test builds a sample, breaks one rule and expects the check to name it."""

    def fails(self, expect: str, over: dict[str, str]) -> None:
        """Build the sample with changes, write the outputs, change nothing more, and expect an error text."""
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build(root, over)
            run(root, "--write")
            code, text = run(root, "--check")
            self.assertEqual(code, 1, text)
            self.assertIn(expect, text)

    def test_good_sample_passes(self) -> None:
        """A complete sample passes after --write."""
        with tempfile.TemporaryDirectory() as tmp:
            build(Path(tmp), {})
            run(Path(tmp), "--write")
            self.assertEqual(run(Path(tmp), "--check"), (0, ""))
            self.assertIn("# References", (Path(tmp) / "src/m.rs").read_text())

    def test_new_function_without_entry_is_named(self) -> None:
        """A public function with no entry and no gap line fails."""
        self.fails("g: write its entry", {"src/m.rs": SRC + "pub fn g() {}\n"})

    def test_incomplete_function_must_be_in_gap_list(self) -> None:
        """A function whose only ref has read none is not complete and needs a gap line."""
        none = FUNCS.replace('"p. 1", read = "direct"', '"missing", read = "none"')
        self.fails("f: it is not complete", "docs/bibliography/functions.toml": none)

    def test_gap_name_not_in_first_gaps_fails(self) -> None:
        """A gap line for a name that is not in first-gaps.txt fails."""
        none = FUNCS.replace('"p. 1", read = "direct"', '"missing", read = "none"')
        self.fails(
            "not in docs/bibliography/first-gaps.txt",
            "docs/bibliography/functions.toml": none,
            "docs/missing-citations.txt": "f\tnobody read the work\n",
        )

    def test_complete_function_in_gap_list_fails(self) -> None:
        """A complete function in the gap list fails."""
        self.fails(
            "f: it is complete",
            "docs/missing-citations.txt": "f\told\n",
            "docs/bibliography/first-gaps.txt": "f\n",
        )

    def test_name_not_in_src_fails(self) -> None:
        """An entry for a function that is not in src/ fails."""
        self.fails("h: no public function", "docs/bibliography/functions.toml": FUNCS + FUNCS.replace('"f"', '"h"'))

    def test_ref_to_unknown_work_fails(self) -> None:
        """A ref that names no work fails."""
        self.fails("work 'zz'", "docs/bibliography/functions.toml": FUNCS.replace("w1", "zz"))

    def test_via_missing_fails(self) -> None:
        """read = via without a via key fails."""
        self.fails("needs `via`", "docs/bibliography/functions.toml": FUNCS.replace('"direct"', '"via"'))

    def test_heading_missing_fails(self) -> None:
        """A method link to a heading that does not exist fails."""
        self.fails("write the section docs/methods/m.md#f", "docs/methods/m.md": "# Methods\n")

    def test_direct_ref_without_locator_fails(self) -> None:
        """A direct ref with locator missing fails."""
        self.fails("needs a locator", "docs/bibliography/functions.toml": FUNCS.replace('"p. 1"', '"missing"'))

    def test_written_file_that_differs_fails(self) -> None:
        """A written file that was changed by hand fails the check."""
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            build(root, {})
            run(root, "--write")
            (root / "docs/bibliography/works.bib").write_text("changed\n")
            code, text = run(root, "--check")
            self.assertEqual(code, 1)
            self.assertIn("works.bib: differs", text)

    def test_spec_read_above_register_fails(self) -> None:
        """A spec citation that says read direct for a work that nobody read fails."""
        none = FUNCS.replace('"p. 1", read = "direct"', '"missing", read = "none"')
        spec = 'name: f\ncitations:\n  - source: "S"\n    work: w1\n    locator: "p. 1"\n    read: direct\n'
        self.fails(
            "citation work 'w1'",
            "docs/bibliography/functions.toml": none,
            "docs/missing-citations.txt": "f\tnobody read the work\n",
            "docs/bibliography/first-gaps.txt": "f\n",
            "spec/f.yaml": spec,
        )

    def test_definition_needs_its_definition(self) -> None:
        """A definition entry with no Definition paragraph is not complete."""
        definition = '["f"]\nkind = "definition"\nmethod = "docs/methods/m.md#f"\n'
        self.fails("f: it is not complete", "docs/bibliography/functions.toml": definition)


if __name__ == "__main__":
    unittest.main()
