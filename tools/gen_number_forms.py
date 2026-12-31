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

import ast
import re
import sys
from fractions import Fraction
from functools import cache
from operator import add, mul, sub, truediv
from pathlib import Path
from typing import NamedTuple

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
WHOLE = {
    "u8",
    "u16",
    "u32",
    "u64",
    "u128",
    "usize",
    "i8",
    "i16",
    "i32",
    "i64",
    "i128",
    "isize",
}
KNOWN = {"Result", "Option", "Error", "Some", "None", "Self"}
EXACT = {ast.Add: add, ast.Sub: sub, ast.Mult: mul, ast.Div: truediv}
BIG = "9_007_199_254_740_993_i64"
WIDTH = 100
FORM = re.compile(r"_(u|propagate|budget|f32|ratio)$")
# Keep closure bounds balanced so callback-taking functions are found as well.
FUNCTION = re.compile(
    r"^pub (?:const )?fn (\w+)(<(?:[^()]|\([^()]*\))*?>)?\(", re.MULTILINE
)


class Param(NamedTuple):
    """One function parameter."""

    name: str
    type: str
    kind: str


class Function(NamedTuple):
    """One public function."""

    name: str
    params: list[Param]
    result: str
    generic: bool
    docs: str

    def reals(self) -> list[Param]:
        """Return parameters that take real numbers."""
        return [p for p in self.params if p.kind in ("real", "list")]


def split_top(text: str) -> list[str]:
    """Split text at commas outside brackets."""
    parts, depth = [""], 0
    for ch in text.replace("->", "\0"):
        depth += (ch in "<[({") - (ch in ">])}")
        if ch == "," and depth == 0:
            parts.append("")
        else:
            parts[-1] += ch
    return [part.strip().replace("\0", "->") for part in parts if part.strip()]


def closing(text: str, start: int) -> int:
    """Return the place after a balanced parameter list."""
    depth = 1
    while depth and start < len(text):
        depth += (text[start] in "([{<") - (text[start] in ")]}>")
        start += 1
    return start


def kind_of(type_: str) -> str:
    """Classify supported parameter types."""
    if type_ == "f64":
        return "real"
    if type_ == "&[f64]":
        return "list"
    if type_ == "&mut [f64]":
        return "out"
    if type_ in WHOLE:
        return "whole"
    if type_.startswith(("&[", "&mut [")):
        inner = type_.removeprefix("&mut ").removeprefix("&[").removesuffix("]")
        if inner in WHOLE:
            return "same"
    return "other" if re.search(r"\bf64\b|\bFn", type_) else "same"


@cache
def names_of(root: Path) -> set[str]:
    """Return identifiers in Rust sources, excluding generated forms."""
    files = [p for p in root.rglob("*.rs") if p.parent.name != "generated"]
    code = "\n".join(
        re.sub(r"//[^\n]*", "", p.read_text(encoding="utf-8")) for p in files
    )
    return set(re.findall(r"\w+", code))


def read_module(module: str) -> list[Function]:
    """Read public functions from a Rust module."""
    text = (
        (ROOT / f"src/{module}.rs").read_text(encoding="utf-8").split("#[cfg(test)]")[0]
    )
    found = []
    for match in FUNCTION.finditer(text):
        end = closing(text, match.end())
        generic = match[2] or ""
        number = re.search(r"\b([A-Z]\w*)\s*:\s*[\w:]*(?:Float|Real|Scalar)\b", generic)
        params = []
        for part in split_top(text[match.end() : end - 1]):
            name, type_ = (" ".join(x.split()) for x in part.split(":", 1))
            type_ = re.sub(rf"\b{number[1]}\b", "f64", type_) if number else type_
            params.append(Param(name.removeprefix("mut "), type_, kind_of(type_)))
        result_match = re.match(
            r"\s*(?:->\s*(.*?))?\s*(?:where\b.*?)?\{", text[end:], re.DOTALL
        )
        result = " ".join((result_match[1] or "()").split()) if result_match else "()"
        if number:
            result = re.sub(rf"\b{number[1]}\b", "f64", result)
        docs = text[: match.start()].rsplit("\n\n", 1)[-1]
        found.append(Function(match[1], params, result, bool(number), docs))
    names = names_of(ROOT / "src")
    return [
        f
        for f in found
        if not (FORM.search(f.name) and "fn " + FORM.sub("", f.name) in names)
    ]


def number(text: str) -> Fraction | None:
    """Parse decimal arithmetic as an exact fraction."""
    plain = re.sub(r"_|f64", "", text).strip()
    try:

        def value(node: ast.expr) -> Fraction:
            if isinstance(node, ast.BinOp) and type(node.op) in EXACT:
                return EXACT[type(node.op)](value(node.left), value(node.right))
            return Fraction(ast.get_source_segment(plain, node) or "")

        return value(ast.parse(plain, mode="eval").body)
    except (SyntaxError, ValueError, ZeroDivisionError):
        return None


def items_of(text: str) -> list[str]:
    """Parse array example items."""
    inner = text.strip("&[] ")
    if ";" in inner:
        item, count = inner.split(";")
        return [item] * int(count)
    return split_top(inner)


def example_of(function: Function, text: str) -> list[str] | None:
    """Check and split an example argument list."""
    args = [] if text == "()" else split_top(text)
    if len(args) != len(function.params) or not text:
        return None
    for param, arg in zip(function.params, args, strict=True):
        items = items_of(arg) if param.kind == "list" else [arg]
        if param.kind in ("real", "list") and any(
            number(item) is None for item in items
        ):
            return None
        if param.kind == "out" and not re.fullmatch(r"&mut \[0\.0; \d+\]", arg):
            return None
    return args


def example_from_docs(function: Function) -> str:
    """Find a valid call in the documentation."""
    if not function.params:
        return "()"
    docs = re.sub(r"^\s*///", "", function.docs, flags=re.MULTILINE)
    for match in re.finditer(rf"\b{function.name}\(", docs):
        text = " ".join(docs[match.end() : closing(docs, match.end()) - 1].split())
        text = re.sub(r"\bricemath_\w+::", "crate::", text)
        if example_of(function, text):
            return ", ".join(split_top(text))
    return "?"


def row_of(function: Function, old: dict[str, str]) -> dict[str, str]:
    """Build one canonical TSV row."""
    row = {column: old.get(column, "") for column in COLUMNS} | {
        "function": function.name
    }
    real = bool(function.reals() or re.search(r"\bf64\b", function.result))
    blocked = any(p.kind == "other" for p in function.params) or (
        function.result.startswith("Result")
        and not function.result.endswith(", Error>")
    )
    row["f64"] = "yes" if real else "-"
    row["f32"] = (
        "native" if function.generic else "-" if blocked or not real else "rounded"
    )
    row["ratio"] = (
        "exact" if row["formula"] else "rounded" if real and row["f32"] != "-" else "-"
    )
    for form in ("f32", "ratio"):
        if old.get(form) == "-" and old.get("reason"):
            row[form] = "-"
    row["uncertain"] = "yes" if f"{function.name}_u" in names_of(ROOT / "src") else "-"
    row["integer"] = "-" if row["ratio"] == "-" else "yes"
    if "-" in (row["f32"], row["ratio"], row["uncertain"]):
        row["reason"] = row["reason"] or ("no real number" if not real else "?")
    if row["ratio"] != "-" or row["f32"] == "rounded":
        row["example"] = row["example"] or example_from_docs(function)
    return row


def rows(module: str) -> list[str]:
    """Return generated list rows for one module."""
    path = LISTS / f"{module}.tsv"
    old: dict[str, dict[str, str]] = {}
    if path.is_file():
        for line in path.read_text(encoding="utf-8").splitlines()[1:]:
            cells = line.split("\t")
            if len(cells) == len(COLUMNS):
                old[cells[0]] = dict(zip(COLUMNS, cells, strict=True))
    return [
        "\t".join(row_of(f, old.get(f.name, {}))[c] for c in COLUMNS) + "\n"
        for f in read_module(module)
    ]


def source_modules() -> list[str]:
    """Return Rust modules with public functions."""
    return [
        p.relative_to(ROOT / "src").with_suffix("").as_posix()
        for p in sorted((ROOT / "src").rglob("*.rs"))
        if p.name != "lib.rs"
        and p.parent.name != "generated"
        and read_module(p.relative_to(ROOT / "src").with_suffix("").as_posix())
    ]


def expected_list(module: str) -> str:
    """Return the canonical list header and rows."""
    path = LISTS / f"{module}.tsv"
    notes = (
        [
            line + "\n"
            for line in path.read_text(encoding="utf-8").splitlines()[1:]
            if line.startswith("#")
        ]
        if path.is_file()
        else []
    )
    return HEAD + "".join(notes) + "".join(rows(module))


def check(*, complete: bool) -> None:
    """Check lists, generated source, and joined list."""
    listed = (
        sorted(
            p.relative_to(LISTS).with_suffix("").as_posix()
            for p in LISTS.rglob("*.tsv")
        )
        if LISTS.is_dir()
        else []
    )
    missing = [m for m in source_modules() if m not in listed]
    bad = (
        [f"{m}: no docs/number-forms/{m}.tsv; run --write {m}" for m in missing]
        if complete
        else []
    )
    for module in listed:
        for path, text in files_of(module).items():
            current = path.read_text(encoding="utf-8") if path.is_file() else ""
            if current != text:
                bad.append(
                    f"{path.relative_to(ROOT)}: is old; run "
                    f"tools/gen_number_forms.py --write {module}"
                )
            if path.suffix == ".tsv":
                bad.extend(
                    f"{path.relative_to(ROOT)}: {line.split(chr(9))[0]}: replace the `?`"
                    for line in text.splitlines()
                    if "?" in line.split("\t")
                )
    lines = JOINED.read_text(encoding="utf-8").splitlines() if JOINED.is_file() else []
    names = {line.split("\t")[0] for line in lines[1:]}
    if (complete or lines) and lines != joined(
        [m for m in listed if complete or m in names]
    ).splitlines():
        bad.append(
            "docs/number-forms.tsv: is old; run tools/gen_number_forms.py --join"
        )
    if bad:
        sys.exit("\n".join(bad))
    print(
        f"number forms: ok, {len(listed)} modules; without a list: {' '.join(missing) or 'none'}"
    )


def files_of(module: str) -> dict[Path, str]:
    """Return expected TSV, generated Rust, and module link."""
    functions = read_module(module)
    path = LISTS / f"{module}.tsv"
    notes = (
        [
            line
            for line in path.read_text(encoding="utf-8").splitlines()[1:]
            if line.startswith("#")
        ]
        if path.is_file()
        else []
    )
    old: dict[str, dict[str, str]] = {}
    if path.is_file():
        for line in path.read_text(encoding="utf-8").splitlines()[1:]:
            cells = line.split("\t")
            if len(cells) == len(COLUMNS):
                old[cells[0]] = dict(zip(COLUMNS, cells, strict=True))
    row_values = [row_of(f, old.get(f.name, {})) for f in functions]
    tsv = (
        HEAD
        + "".join(note + "\n" for note in notes)
        + "".join("\t".join(r[c] for c in COLUMNS) + "\n" for r in row_values)
    )
    generated = render(module, functions, row_values, notes)
    source = ROOT / f"src/{module}.rs"
    current = source.read_text(encoding="utf-8")
    link = f'#[rustfmt::skip]\n#[path = "generated/{source.name}"]\nmod forms;\npub use forms::*;\n'
    if generated and link not in current:
        before, mark, after = current.partition("#[cfg(test)]")
        current = before.rstrip() + "\n\n" + link + (f"\n{mark}{after}" if mark else "")
    return {
        path: tsv,
        source.parent / "generated" / source.name: generated,
        source: current,
    }


def render(
    module: str,
    functions: list[Function],
    rows_: list[dict[str, str]],
    notes: list[str],
) -> str:
    """Render generated forms and their tests."""
    del module, notes
    forms = []
    for f, row in zip(functions, rows_, strict=True):
        for form, result in (
            ("f32", row["f32"] == "rounded"),
            ("ratio", row["ratio"] != "-"),
        ):
            if result:
                forms.append(form_text(f, form))
    if not forms:
        return ""
    code = "\n".join(forms)
    imports = [
        name
        for name in ("Error", "ExactNumber", "number")
        if re.search(rf"\b{name}\b", code)
    ]
    return (
        "// @generated by tools/gen_number_forms.py. Do not edit.\n//! Generated number forms.\n\n"
        + (f"use crate::{{{', '.join(imports)}}};\n\n" if imports else "")
        + "".join(forms)
    )


def form_text(function: Function, form: str) -> str:
    """Render wrapper signature and body for one function form."""
    params: list[str] = []
    args: list[str] = []
    lines: list[str] = []
    for param in function.params:
        if param.kind == "real":
            input_type = "f32" if form == "f32" else "impl ExactNumber"
            params.append(f"{param.name}: {input_type}")
            args.append(
                f"f64::from({param.name})"
                if form == "f32"
                else f'number::real({param.name}, "{param.name}")?'
            )
        elif param.kind == "list":
            input_type = "f32" if form == "f32" else "impl ExactNumber"
            params.append(f"{param.name}: &[{input_type}]")
            lines.append(f"    let mut {param.name}_f64 = [0.0; {param.name}.len()];")
            if form == "f32":
                lines.append(
                    f"    for (out, &input) in {param.name}_f64.iter_mut().zip({param.name}) {{"
                    f" *out = f64::from(input); }}"
                )
            else:
                lines.append(
                    f"    for (out, &input) in {param.name}_f64.iter_mut().zip({param.name}) {{"
                    f' *out = number::real(input, "{param.name}")?; }}'
                )
            args.append(f"&{param.name}_f64")
        else:
            params.append(f"{param.name}: {param.type}")
            args.append(param.name)
    result = function.result
    if form == "f32" and result == "f64":
        result = "Result<f32, Error>"
    elif form == "ratio":
        result = "Result<f64, Error>"
    lines.append(
        f"    let value = super::{function.name}({', '.join(args)});"
        if not function.result.startswith("Result")
        else f"    let value = super::{function.name}({', '.join(args)})?;"
    )
    if form == "f32" and function.result == "f64":
        lines.append("    number::single(value)")
    elif form == "ratio" or function.result.startswith("Result"):
        lines.append("    Ok(value)")
    else:
        lines.append("    value")
    return (
        f"/// [`{function.name}`](super::{function.name}) with `{form}` numbers.\n"
        f"pub fn {function.name}_{form}({', '.join(params)}) -> {result} {{\n"
        + "\n".join(lines)
        + "\n}\n\n"
    )


def joined(listed: list[str]) -> str:
    """Return the joined module list."""
    return (
        "module\t"
        + HEAD
        + "".join(f"{module}\t{line}" for module in listed for line in rows(module))
    )


def main() -> None:
    """Run the requested command."""
    args = sys.argv[1:]
    if args and args[0] == "--write" and len(args) > 1:
        for module in args[1:]:
            for path, text in files_of(module).items():
                if text:
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.write_text(text, encoding="utf-8")
                elif path.is_file():
                    path.unlink()
    elif args == ["--join"]:
        JOINED.write_text(
            joined([m for m in source_modules() if (LISTS / f"{m}.tsv").is_file()]),
            encoding="utf-8",
        )
    elif args and set(args) <= {"--check", "--complete"}:
        check(complete="--complete" in args)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
