#!/usr/bin/env python3
"""Check that each language folder has each function of the C header (standard library only).

Usage: check_language_functions.py [--root DIR] [--only LANG] [--self-test]
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HEADERS = "capi/include"
PREFIX = "rm_combinatorics_"
EXCEPTIONS = "docs/language-coverage.md"

# Source roots of each language. A README counts for cobol only: a program calls the C function
# directly and the page documents the call.
SOURCES = {
    "go": ["go"],
    "python": ["python"],
    "wasm": ["wasm/src", "wasm/js"],
    "r": ["r/R", "r/src"],
    "perl": ["perl/lib"],
    "java": ["java/src/main"],
    "csharp": ["csharp/src"],
    "ada": ["ada/src"],
    "fortran": ["fortran/src"],
    "matlab": ["matlab/generated", "matlab/src"],
    "excel": ["excel/src", "excel/generated"],
    "excel-xll": ["excel-xll/src"],
    "cobol": ["cobol"],
}
SKIP_DIRS = {"test", "tests", "t", "examples", "example", "replay", "target", "node_modules"}
SKIP_SUFFIX = {".md"}
README_LANGS = {"cobol"}

# One table of name rules.
# Functions a user does not call: they are skipped (status text, error kind, work length, struct size).
NOT_USER_CALLED = re.compile(r"(status_text|error_kind|work_len|struct_size|^detail$|^u128$)")
# Endings that are handled: an identifier with one of them counts for the base name.
ENDINGS = ("_f32", "_u", "_propagate", "_with", "_batch", "_detail")
# Other names: (language, function) -> (identifier, file name part). The prefix is already removed.
# Go and Ada put the function in a module and drop the group word from its name.
ALIASES = {
    ("go", "permutation_rank"): ("rank", "permutation"),
    ("go", "permutation_unrank"): ("unrank", "permutation"),
    ("ada", "permutation_rank"): ("rank", "permutation"),
    ("ada", "permutation_unrank"): ("unrank", "permutation"),
    ("r", "order"): ("permutation_order", ""),
}
BAD_REASONS = re.compile(r"not\s+(written|done|implemented)\s+yet|todo|tbd|^\s*$|later|missing", re.I)


def norm(name):
    return name.lower().replace("_", "")


def header_functions(root):
    names = []
    for h in sorted((root / HEADERS).glob("*.h")):
        names += re.findall(r"\b" + PREFIX + r"(\w+)\s*\(", h.read_text())
    names = [n for n in dict.fromkeys(names) if not NOT_USER_CALLED.search(n)]
    if not names:
        sys.exit("ERROR: no function name found in " + HEADERS)
    return names


def source_files(root, lang):
    out = []
    for d in SOURCES[lang]:
        base = root / d
        if not base.is_dir():
            continue
        for p in sorted(base.rglob("*")):
            rel = p.relative_to(base).parts
            if not p.is_file() or SKIP_DIRS & set(rel[:-1]) or p.name.endswith(("_test.go", ".swp")):
                continue
            if p.suffix in SKIP_SUFFIX and lang not in README_LANGS:
                continue
            if p.suffix in SKIP_SUFFIX and p.name != "README.md":
                continue
            out.append(p)
    return out


def identifiers(path):
    text = path.name + " " + path.read_text(errors="ignore")
    ids = {norm(i) for i in re.findall(r"\w+", text)}
    extra = set()
    for i in re.findall(r"\w+", text):
        for e in ENDINGS:
            if i.lower().endswith(e):
                extra.add(norm(i[: -len(e)]))
    return ids | extra


def present(root, lang, names):
    files = source_files(root, lang)
    per_file = [(p, identifiers(p)) for p in files]
    allids = set().union(*[s for _, s in per_file]) if per_file else set()
    found = set()
    for n in names:
        if norm(n) in allids or norm(PREFIX + n) in allids:
            found.add(n)
            continue
        alias = ALIASES.get((lang, n))
        if alias:
            ident, part = alias
            if any(part in p.name and norm(ident) in s for p, s in per_file):
                found.add(n)
    return found


def read_exceptions(root, langs, names, errors):
    path = root / EXCEPTIONS
    rows = []
    if not path.is_file():
        errors.append("missing " + EXCEPTIONS)
        return rows
    for line in path.read_text().splitlines():
        cells = [c.strip().strip("`") for c in line.strip().strip("|").split("|")]
        if len(cells) != 3 or not line.lstrip().startswith("|"):
            continue
        if cells[0].lower() == "language" or set(cells[0]) <= set("-: "):
            continue
        rows.append(tuple(cells))
    return rows


def run(root, only=None):
    errors = []
    names = header_functions(root)
    langs = [only] if only else list(SOURCES)
    rows = read_exceptions(root, langs, names, errors) if not only else []
    excused = {}
    for lang, func, reason in rows:
        if lang not in SOURCES:
            errors.append(f"{EXCEPTIONS}: unknown language {lang}")
        elif func.startswith("*"):
            if not any(n.endswith(func[1:]) for n in names):
                errors.append(f"{EXCEPTIONS}: {lang} {func}: not necessary, no such function in the header")
        elif func not in names:
            errors.append(f"{EXCEPTIONS}: {lang} {func}: not necessary, no such function in the header")
        if BAD_REASONS.search(reason):
            errors.append(f"{EXCEPTIONS}: {lang} {func}: the reason '{reason}' is not a reason")
        excused[(lang, func)] = False
    lines = []
    for lang in langs:
        found = present(root, lang, names)
        for n in names:
            keys = [(lang, n)] + [(lang, k) for k in {f for _, f in excused if f.startswith("*") and n.endswith(f[1:])}]
            hit = [k for k in keys if k in excused]
            if n in found:
                if (lang, n) in excused:
                    errors.append(f"{EXCEPTIONS}: {lang} {n}: not necessary, the function is there")
                continue
            if hit:
                for k in hit:
                    excused[k] = True
                continue
            errors.append(f"{lang}: missing function {n}")
        for (l, f), used in excused.items():
            if l == lang and f.startswith("*") and not used:
                errors.append(f"{EXCEPTIONS}: {l} {f}: not necessary, every matching function is there")
        lines.append(f"{lang}: {len(found)} of {len(names)} functions" + ("" if len(found) == len(names) else " (see exceptions)"))
    return lines, errors


def self_test(root):
    lang, func = "python", None
    names = header_functions(root)
    func = names[0]
    with tempfile.TemporaryDirectory() as tmp:
        t = Path(tmp)
        shutil.copytree(root / HEADERS, t / HEADERS)
        shutil.copytree(root / "python", t / "python", ignore=shutil.ignore_patterns("target", "__pycache__"))
        pat = re.compile(r"_?".join(func.split("_")), re.I)
        for p in (t / "python").rglob("*"):
            if p.is_file() and p.suffix in (".py", ".pyi", ".toml"):
                p.write_text(pat.sub("removedname", p.read_text()))
        lines, errors = run(t, only=lang)
    if not any(lang in e and func in e for e in errors):
        print(f"SELF-TEST FAILED: the check did not name {lang} {func}: {errors}")
        return 1
    # An exception with a bad reason and one for a function that is there must fail.
    with tempfile.TemporaryDirectory() as tmp:
        t = Path(tmp)
        shutil.copytree(root / HEADERS, t / HEADERS)
        shutil.copytree(root / "python", t / "python", ignore=shutil.ignore_patterns("target", "__pycache__"))
        (t / "docs").mkdir()
        for reason in ("not written yet", "a good reason"):
            (t / EXCEPTIONS).write_text(f"| language | function | other name or reason |\n|---|---|---|\n| python | {func} | {reason} |\n")
            _, errors = run(t)
            if not errors:
                print("SELF-TEST FAILED: a bad exception did not fail")
                return 1
    print(f"SELF-TEST OK: the check names python {func} when it is removed")
    return 0


def main(argv):
    root = Path(".")
    only = None
    if "--root" in argv:
        root = Path(argv[argv.index("--root") + 1])
    if "--only" in argv:
        only = argv[argv.index("--only") + 1]
    if "--self-test" in argv:
        return self_test(root)
    lines, errors = run(root, only)
    print("\n".join(lines))
    for e in errors:
        print("ERROR: " + e)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
