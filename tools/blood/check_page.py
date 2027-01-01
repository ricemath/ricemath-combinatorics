"""Check the Blood example and account for every public Rust function."""

import re
import runpy
import sys
from pathlib import Path

NATIVE = runpy.run_path(str(Path(__file__).with_name("check_native.py")))
sources = NATIVE["sources"]
tokens = NATIVE["tokens"]


def public_names(paths: list[Path]) -> set[str]:
    """Read free public function names, including generic and const functions."""
    names = set()
    for path in paths:
        code = " ".join(tokens(path.read_text()))
        names.update(re.findall(r"\bpub (?:const |async )?fn (\w+) (?=[<(])", code))
    return names


def faults(root: Path, output: Path | None = None) -> list[str]:
    """Return page, source parity, and optional live output errors."""
    page = root / "blood/README.md"
    if not page.is_file():
        return ["blood/README.md: missing user page"]
    text = page.read_text()
    errors = []
    for required in ("pre-alpha", "not for production use", "0.0.25 only"):
        if required not in text:
            errors.append(f"blood/README.md: missing {required}")
    examples = re.findall(r"^```blood\n(.*?)^```", text, re.MULTILINE | re.DOTALL)
    example = root / "blood/example/main.blood"
    if len(examples) != 1 or not example.is_file() or examples[0] != example.read_text():
        errors.append("blood/README.md: example code differs from blood/example/main.blood")
    expected = re.findall(r"Output:\s*```text\n(.*?)```", text, re.DOTALL)
    if len(expected) != 1:
        errors.append("blood/README.md: expected one example output block")
    elif output is not None and output.read_text() != expected[0]:
        errors.append("blood/README.md: example output differs from live output")
    lines = re.findall(r"^Not in this language: (.+)$", text, re.MULTILINE)
    absent = set(re.findall(r"`(\w+)`", lines[0])) if len(lines) == 1 else set()
    if len(lines) != 1:
        errors.append("blood/README.md: expected one Not in this language: line")
    for suffix in ("_ratio", "_i64", "_u", "_propagate"):
        if suffix not in absent:
            errors.append(f"blood/README.md: missing number forms {suffix}")
    rust = public_names(list((root / "src").rglob("*.rs")))
    blood_paths = sources(root / "blood/combinatorics")
    blood = public_names(blood_paths)
    errors.extend(f"blood/README.md: unaccounted public function {n}" for n in sorted(rust - blood - absent))
    for path in blood_paths:
        for name, reason in re.findall(r"^// Not ported: (\w+): (.+)$", path.read_text(), re.MULTILINE):
            if name not in absent or reason not in lines[0]:
                errors.append(f"blood/README.md: missing Not ported: {name}: {reason}")
    report = (root / "blood/COMPILER-BUGS.md").read_text()
    if re.search(r"^## (?!Section outline).+", report, re.MULTILINE) and "COMPILER-BUGS.md" not in text:
        errors.append("blood/README.md: missing compiler fault report link")
    return errors


def main() -> int:
    """Check sources and, when supplied, the example's current output."""
    output = Path(sys.argv[2]) if sys.argv[1:2] == ["--output"] else None
    errors = faults(Path.cwd(), output)
    print("\n".join(errors) or "Blood user page, example and public names: ok")
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
