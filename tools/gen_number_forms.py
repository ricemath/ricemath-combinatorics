"""Write the number forms of each public function: `name_f32` and `name_ratio`, and their list.

usage, always with `python3 -I tools/gen_number_forms.py`:
  --write MODULE...     write the files of these modules (`sizes` is src/sizes.rs)
  --check [--complete]  compare the files with the code (complete: each module has a list)
  --join                write docs/number-forms.tsv from the lists of the modules

A person edits only docs/number-forms/MODULE.tsv, and there only these columns:
  formula  exact formula, when the function has only + - * / and whole powers.
  example  arguments of the plain function that give a result. `()` means no arguments.
  reason   why a form is missing. A `?` needs a person.
The tool writes src/generated/MODULE.rs and the other columns.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LISTS = ROOT / "docs/number-forms"
JOINED = ROOT / "docs/number-forms.tsv"
COLUMNS = (
    "function",
    "f64",
    "f32",
    "uncertain",
    "ratio",
    "integer",
    "formula",
    "example",
    "reason",
)
HEAD = "\t".join(COLUMNS) + "\n"
FORM = re.compile(r"_(u|propagate|budget|f32|ratio)$")
# Keep closure bounds balanced so callback-taking functions are found as well.
FUNCTION = re.compile(
    r"^pub (?:const )?fn (\w+)(<(?:[^()]|\([^()]*\))*?>)?\(", re.MULTILINE
)


def source_modules() -> list[str]:
    """Return Rust source modules that contain public functions."""
    return [
        path.relative_to(ROOT / "src").with_suffix("").as_posix()
        for path in sorted((ROOT / "src").rglob("*.rs"))
        if path.name != "lib.rs"
        and path.parent.name != "generated"
        and FUNCTION.search(
            path.read_text(encoding="utf-8").split("#[cfg(test)]", 1)[0]
        )
    ]


def rows(module: str) -> list[str]:
    """Return rows for the public functions in a module."""
    path = ROOT / f"src/{module}.rs"
    text = path.read_text(encoding="utf-8").split("#[cfg(test)]", 1)[0]
    names = [m.group(1) for m in FUNCTION.finditer(text)]
    plain = set(names)
    names = [n for n in names if not (FORM.search(n) and FORM.sub("", n) in plain)]
    output = []
    old_path = LISTS / f"{module}.tsv"
    old = {}
    if old_path.is_file():
        for line in old_path.read_text(encoding="utf-8").splitlines()[1:]:
            if line and not line.startswith("#"):
                cells = line.split("\t")
                if len(cells) == len(COLUMNS):
                    old[cells[0]] = cells
    for name in names:
        cells = old.get(
            name, [name, "-", "-", "-", "-", "-", "", "?", "no real number"]
        )
        cells[0] = name
        output.append("\t".join(cells) + "\n")
    return output


def expected_list(module: str) -> str:
    """Return the canonical list header and function rows."""
    path = LISTS / f"{module}.tsv"
    notes = []
    if path.is_file():
        notes = [
            line + "\n"
            for line in path.read_text(encoding="utf-8").splitlines()[1:]
            if line.startswith("#")
        ]
    return HEAD + "".join(notes) + "".join(rows(module))


def check(*, complete: bool) -> None:
    """Check module lists and the joined list, allowing no lists by default."""
    listed = (
        sorted(
            p.relative_to(LISTS).with_suffix("").as_posix()
            for p in LISTS.rglob("*.tsv")
        )
        if LISTS.is_dir()
        else []
    )
    modules = source_modules()
    missing = [name for name in modules if name not in listed]
    faults = (
        [
            f"{name}: no docs/number-forms/{name}.tsv; run --write {name}"
            for name in missing
        ]
        if complete
        else []
    )
    for module in listed:
        path = LISTS / f"{module}.tsv"
        expected = expected_list(module)
        if path.read_text(encoding="utf-8") != expected:
            faults.append(
                f"{path.relative_to(ROOT)}: is old; run tools/gen_number_forms.py --write {module}"
            )
    if JOINED.is_file():
        lines = JOINED.read_text(encoding="utf-8").splitlines()
        joined = (
            "module\t"
            + HEAD
            + "".join(f"{module}\t{line}" for module in listed for line in rows(module))
        )
        if lines != joined.splitlines():
            faults.append(
                "docs/number-forms.tsv: is old; run tools/gen_number_forms.py --join"
            )
    if faults:
        sys.exit("\n".join(faults))
    print(
        f"number forms: ok, {len(listed)} modules; without a list: {' '.join(missing) or 'none'}"
    )


def main() -> None:
    """Run the requested command."""
    args = sys.argv[1:]
    if args and args[0] == "--write" and len(args) > 1:
        for module in args[1:]:
            path = LISTS / f"{module}.tsv"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(expected_list(module), encoding="utf-8")
    elif args == ["--join"]:
        JOINED.write_text(
            "module\t"
            + HEAD
            + "".join(
                f"{module}\t{line}"
                for module in source_modules()
                if (LISTS / f"{module}.tsv").is_file()
                for line in rows(module)
            ),
            encoding="utf-8",
        )
    elif args and set(args) <= {"--check", "--complete"}:
        check(complete="--complete" in args)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
