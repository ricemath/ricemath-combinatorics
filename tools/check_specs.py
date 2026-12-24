"""Check the spec files against the source: python3 -I tools/check_specs.py.

Fails when a public function is in no spec, when a spec names a function that does not exist, when a
key is missing, or when a test file or fixture function does not exist. Standard library only.
The spec files use a small YAML subset: `key: value`, `key: |` blocks, lists of values and lists
of maps with scalar values. A quoted value is JSON text.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULES = ["arithmetic", "combination", "gray", "necklace", "partition", "permutation", "tree"]
KEYS = [
    "name", "module", "status", "functions", "signatures", "summary", "fixture",
    "formula", "range_note", "citations", "validation", "types",
]
CITATION_KEYS = ["source", "locator", "read"]
VALIDATION_KEYS = ["route", "what", "test"]


def scalar(text: str) -> object:
    """Read one value: JSON text when quoted, else the bare text."""
    text = text.strip()
    return json.loads(text) if text.startswith('"') else text


def parse(text: str) -> dict[str, object]:
    """Read one spec file."""
    result: dict[str, object] = {}
    lines = text.splitlines()
    i = 0
    while i < len(lines):
        line = lines[i]
        i += 1
        match = re.fullmatch(r"([a-z_]+):(?: (.*))?", line)
        if not match:
            raise ValueError(f"line not understood: {line!r}")
        key, rest = match.group(1), match.group(2)
        if rest == "|":
            block = []
            while i < len(lines) and lines[i].startswith("  "):
                block.append(lines[i][2:])
                i += 1
            result[key] = "\n".join(block)
        elif rest is None:
            items: list[object] = []
            while i < len(lines) and lines[i].startswith("  "):
                item = lines[i]
                i += 1
                if item.startswith("  - ") and re.match(r"  - [a-z_]+: ", item):
                    entry = {}
                    k, v = item[4:].split(": ", 1)
                    entry[k] = scalar(v)
                    while i < len(lines) and lines[i].startswith("    "):
                        k, v = lines[i][4:].split(": ", 1)
                        entry[k] = scalar(v)
                        i += 1
                    items.append(entry)
                elif item.startswith("  - "):
                    items.append(scalar(item[4:]))
                else:
                    raise ValueError(f"line not understood: {item!r}")
            result[key] = items
        else:
            result[key] = scalar(rest)
    return result


def public_functions() -> dict[str, set[str]]:
    """The `pub fn` items at module level in each source file."""
    found = {}
    for module in MODULES:
        text = (ROOT / "src" / f"{module}.rs").read_text(encoding="utf-8")
        found[module] = set(re.findall(r"^pub (?:const )?fn (\w+)", text, re.MULTILINE))
    return found


def fixture_functions() -> set[str]:
    """The function names of the fixture file."""
    text = (ROOT / "tests/fixtures/values.tsv").read_text(encoding="utf-8")
    return {line.split("\t")[0] for line in text.splitlines()[2:] if line}


def check_spec(path: Path, spec: dict[str, object], public: dict[str, set[str]],
               fixtures: set[str]) -> tuple[list[str], set[tuple[str, str]]]:
    """Check one spec; return its errors and the (module, function) pairs it covers."""
    errors = []
    covered = set()
    name = path.name
    for key in KEYS:
        if key not in spec:
            errors.append(f"{name}: key {key} is missing")
    module = spec.get("module")
    functions = spec.get("functions")
    if not isinstance(module, str) or module not in public:
        errors.append(f"{name}: module {module!r} is not a module of the crate")
    elif isinstance(functions, list):
        for function in functions:
            if function in public[module]:
                covered.add((module, function))
            else:
                errors.append(f"{name}: function {function} does not exist in src/{module}.rs")
    fixture = spec.get("fixture")
    if isinstance(fixture, str) and fixture != "none":
        match = re.fullmatch(r"tests/fixtures/values\.tsv function=(\w+)", fixture)
        if not match or match.group(1) not in fixtures:
            errors.append(f"{name}: fixture {fixture!r} names no fixture function")
    for key, fields in (("citations", CITATION_KEYS), ("validation", VALIDATION_KEYS)):
        entries = spec.get(key)
        for entry in entries if isinstance(entries, list) else []:
            if not isinstance(entry, dict) or [f for f in fields if f not in entry]:
                errors.append(f"{name}: an entry of {key} lacks one of {fields}")
    for entry in spec.get("validation", []) if isinstance(spec.get("validation"), list) else []:
        if isinstance(entry, dict):
            if entry.get("route") not in {"O", "S", "X", "P"}:
                errors.append(f"{name}: route {entry.get('route')!r} is not O, S, X or P")
            if not (ROOT / str(entry.get("test"))).is_file():
                errors.append(f"{name}: test file {entry.get('test')} does not exist")
    for entry in spec.get("citations", []) if isinstance(spec.get("citations"), list) else []:
        if isinstance(entry, dict) and entry.get("read") not in {"direct", "none"}:
            errors.append(f"{name}: read {entry.get('read')!r} is not direct or none")
    return errors, covered


def main() -> int:
    """Check every spec file; return the exit code."""
    public = public_functions()
    fixtures = fixture_functions()
    errors: list[str] = []
    covered: set[tuple[str, str]] = set()
    for path in sorted((ROOT / "spec").glob("*.yaml")):
        try:
            spec = parse(path.read_text(encoding="utf-8"))
        except ValueError as problem:
            errors.append(f"{path.name}: {problem}")
            continue
        found, pairs = check_spec(path, spec, public, fixtures)
        errors += found
        covered |= pairs
    for module, names in public.items():
        errors += [f"src/{module}.rs: pub fn {n} is in no spec" for n in sorted(names)
                   if (module, n) not in covered]
    print("\n".join(errors) or "specs: OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
