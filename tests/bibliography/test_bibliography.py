"""Tests of tools/bibliography.py on a small sample repository.

Run: python3 -I tests/bibliography/test_bibliography.py. The project has no pytest, so the end of
this file runs each `test_` function.
"""

import contextlib
import importlib.util
import io
import sys
import tempfile
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent.parent / "tools" / "bibliography.py"
SPEC = importlib.util.spec_from_file_location("bibliography", TOOL)
if SPEC is None or SPEC.loader is None:
    sys.exit("cannot load tools/bibliography.py")
BIB = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BIB)

WORKS = '[w1]\nkind = "paper"\nauthors = ["A, B."]\ntitle = "T"\nyear = 1999\nchecked = "no"\n'
FUNCS = (
    '["f"]\nkind = "algorithm"\nmethod = "docs/methods/m.md#f"\n'
    'refs = [{ work = "w1", locator = "p. 1", read = "direct", role = "formula" }]\n'
)
NONE = FUNCS.replace('"p. 1", read = "direct"', '"missing", read = "none"')
SRC = "/// Doc.\npub fn f(x: u8) -> u8 {\n    x\n}\n"
PATHS = {
    "src": "src/m.rs",
    "works": "docs/bibliography/works.toml",
    "funcs": "docs/bibliography/functions.toml",
    "method": "docs/methods/m.md",
    "gaps": "docs/missing-citations.txt",
    "first": "docs/bibliography/first-gaps.txt",
    "spec": "spec/f.yaml",
}
SPEC_NONE = 'name: f\ncitations:\n  - source: "S"\n    locator: "missing"\n    read: none\n'


def build(root: Path, over: dict[str, str]) -> None:
    """Write the sample repository; `over` replaces the text of some files."""
    files = {
        "src": SRC,
        "works": WORKS,
        "funcs": FUNCS,
        "method": "# Methods\n\n## f\n\nText.\n",
        "gaps": "",
        "first": "",
        "spec": SPEC_NONE,
    }
    files.update(over)
    for key, text in files.items():
        path = root / PATHS[key]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)


def run(root: Path, flag: str) -> tuple[int, str]:
    """Run the tool; return the exit code and what it printed on stderr."""
    err = io.StringIO()
    with contextlib.redirect_stderr(err):
        code = BIB.main([flag, "--root", str(root)])
    return code, err.getvalue()


def fails(expect: str, **over: str) -> None:
    """Build the sample with changes, write the outputs, and expect the check to fail."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        build(root, over)
        run(root, "--write")
        code, text = run(root, "--check")
        assert code == 1, text
        assert expect in text, text


def test_good_sample_passes() -> None:
    """A complete sample passes after --write."""
    with tempfile.TemporaryDirectory() as tmp:
        build(Path(tmp), {})
        run(Path(tmp), "--write")
        assert run(Path(tmp), "--check") == (0, "")
        assert "# References" in (Path(tmp) / "src/m.rs").read_text()


def test_new_function_without_entry_is_named() -> None:
    """A public function with no entry and no gap line fails."""
    fails("g: write its entry", src=SRC + "pub fn g() {}\n")


def test_incomplete_function_must_be_in_gap_list() -> None:
    """A function whose only ref has read none is not complete and needs a gap line."""
    fails("f: it is not complete", funcs=NONE)


def test_gap_name_not_in_first_gaps_fails() -> None:
    """A gap line for a name that is not in first-gaps.txt fails."""
    fails("not in docs/bibliography/first-gaps.txt", funcs=NONE, gaps="f\tnobody read the work\n")


def test_complete_function_in_gap_list_fails() -> None:
    """A complete function in the gap list fails."""
    fails("f: it is complete", gaps="f\told\n", first="f\n")


def test_name_not_in_src_fails() -> None:
    """An entry for a function that is not in src/ fails."""
    fails("h: no public function", funcs=FUNCS + FUNCS.replace('"f"', '"h"'))


def test_ref_to_unknown_work_fails() -> None:
    """A ref that names no work fails."""
    fails("work 'zz'", funcs=FUNCS.replace("w1", "zz"))


def test_via_missing_fails() -> None:
    """A ref with read via and no via key fails."""
    fails("needs `via`", funcs=FUNCS.replace('"direct"', '"via"'))


def test_heading_missing_fails() -> None:
    """A method link to a heading that does not exist fails."""
    fails("write the section docs/methods/m.md#f", method="# Methods\n")


def test_direct_ref_without_locator_fails() -> None:
    """A direct ref whose locator is missing fails."""
    fails("needs a locator", funcs=FUNCS.replace('"p. 1"', '"missing"'))


def test_made_file_is_written_not_compared() -> None:
    """works.bib is not in git: --check writes it again and does not compare it."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        build(root, {})
        run(root, "--write")
        good = (root / "docs/bibliography/works.bib").read_text()
        (root / "docs/bibliography/works.bib").write_text("changed\n")
        code, text = run(root, "--check")
        assert code == 0, text
        assert (root / "docs/bibliography/works.bib").read_text() == good


def test_rust_doc_that_differs_fails() -> None:
    """A rustdoc References part that was changed by hand fails the check."""
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        build(root, {})
        run(root, "--write")
        path = root / "src/m.rs"
        path.write_text(path.read_text().replace("/// # References", "/// # Changed"))
        code, text = run(root, "--check")
        assert code == 1
        assert "differs" in text


def test_spec_read_above_register_fails() -> None:
    """A spec citation that says read direct for a work that nobody read fails."""
    spec = SPEC_NONE.replace(
        '    locator: "missing"\n    read: none', "    work: w1\n    read: direct"
    )
    fails("citation work 'w1'", funcs=NONE, gaps="f\tnobody read\n", first="f\n", spec=spec)


def test_definition_needs_its_definition() -> None:
    """A definition entry with no Definition paragraph is not complete."""
    definition = '["f"]\nkind = "definition"\nmethod = "docs/methods/m.md#f"\n'
    fails("f: it is not complete", funcs=definition)


if __name__ == "__main__":
    TESTS = [f for name, f in sorted(globals().items()) if name.startswith("test_")]
    for test in TESTS:
        test()
    print(f"{len(TESTS)} tests passed")
