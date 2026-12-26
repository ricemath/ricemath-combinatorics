"""Keep the register of sources and methods true.

Run: python3 -I tools/bibliography.py --check, or --write.
The register is docs/bibliography/works.toml (one table for each work) and
docs/bibliography/functions.toml (one table for each public function).
See docs/bibliography/README.md.
`--check` fails with the name and what to write. `--write` makes works.bib,
docs/pages/bibliography.md, the `# References` part of each function's rustdoc,
a Sources line in docs/pages/functions.md and one README line.
Standard library only.
"""

import re
import sys
import tomllib
from pathlib import Path

BASE = Path(__file__).resolve().parent.parent
KINDS = {"published", "textbook", "derived", "definition", "algorithm", "constants", "same-as"}
WORK_KINDS = {"paper", "book", "standard", "report", "dataset", "web", "code"}
ROLES = {"formula", "algorithm", "constants", "range", "see-also"}
RANK = {"none": 0, "via": 1, "direct": 2}
WORDS = {
    "none": "nobody read it",
    "via": "read through another work",
    "direct": "read directly",
}
FN = re.compile(r"^pub (?:const )?fn (\w+)", re.MULTILINE)
GAPS = "docs/missing-citations.txt"
FIRST = "docs/bibliography/first-gaps.txt"
BEGIN, END = "<!-- bibliography:start -->", "<!-- bibliography:end -->"


class Register:
    """The files that the check reads."""

    def __init__(self, root: Path) -> None:
        """Read every input of the check."""
        self.root = root
        self.works = self.toml("docs/bibliography/works.toml")
        self.funcs = self.toml("docs/bibliography/functions.toml")
        self.gaps = {}
        for line in self.lines(GAPS):
            name, _, reason = line.partition("\t")
            self.gaps[name] = reason.strip()
        self.first = set(self.lines(FIRST))
        self.public: dict[str, str] = {}
        for path in sorted((root / "src").glob("*.rs")):
            for name in FN.findall(path.read_text()):
                self.public[name] = path.stem

    def toml(self, rel: str) -> dict[str, dict]:
        """Read a TOML file, or an empty table when it is missing."""
        path = self.root / rel
        return tomllib.loads(path.read_text()) if path.exists() else {}

    def lines(self, rel: str) -> list[str]:
        """Read the non-empty lines of a file."""
        path = self.root / rel
        return [x for x in path.read_text().splitlines() if x.strip()] if path.exists() else []

    def section(self, method: str) -> str | None:
        """Return the text of a method section, or None when the file or heading is missing."""
        file, _, anchor = method.partition("#")
        path = self.root / file
        if not path.exists():
            return None
        found, body = False, []
        for line in path.read_text().splitlines():
            if line.startswith("#"):
                if found:
                    break
                found = slug(line.lstrip("#")) == anchor
            elif found:
                body.append(line)
        return "\n".join(body) if found else None

    def complete(self, name: str) -> bool:
        """Say whether the function is complete by the rule of the register."""
        entry = self.funcs.get(name)
        if entry is None:
            return False
        kind = entry.get("kind")
        if kind == "same-as":
            return entry.get("of") != name and self.complete(str(entry.get("of")))
        if kind in ("definition", "derived"):
            text = self.section(str(entry.get("method", "")))
            marker = "**Definition.**" if kind == "definition" else "**Derivation.**"
            return text is not None and marker in text
        return any(sourced(r) for r in entry.get("refs", []))


def slug(heading: str) -> str:
    """Make the anchor of a heading."""
    return re.sub(r"[^a-z0-9_\- ]", "", heading.strip().lower()).replace(" ", "-")


def sourced(ref: dict) -> bool:
    """Say whether a ref has a locator and a read source."""
    return ref.get("read") in ("direct", "via") and ref.get("locator", "missing") not in (
        "",
        "missing",
    )


def check_entry(reg: Register, name: str, entry: dict) -> list[str]:
    """Check one function entry."""
    kind = entry.get("kind")
    errors = []
    if name not in reg.public:
        errors.append(f"{name}: no public function of this name in src/; remove the entry")
    if kind not in KINDS:
        return [*errors, f"{name}: kind must be one of {sorted(KINDS)}"]
    if kind == "same-as":
        if entry.get("of") not in reg.funcs or entry.get("refs"):
            errors.append(
                f"{name}: same-as needs `of` = a plain function that has an entry, and no refs"
            )
    else:
        method = str(entry.get("method", ""))
        if reg.section(method) is None:
            errors.append(
                f"{name}: write the section {method or 'docs/methods/<module>.md#<heading>'}"
            )
        if not entry.get("refs") and kind not in ("definition", "derived"):
            errors.append(f"{name}: write at least one ref")
    for ref in entry.get("refs", []):
        errors += check_ref(reg, name, ref)
    return errors


def check_ref(reg: Register, name: str, ref: dict) -> list[str]:
    """Check one ref of a function."""
    errors = []
    if ref.get("work") not in reg.works:
        errors.append(f"{name}: the ref names work {ref.get('work')!r}; add it to works.toml")
    if ref.get("read") not in RANK or ref.get("role") not in ROLES:
        errors.append(f"{name}: a ref needs read in {sorted(RANK)} and role in {sorted(ROLES)}")
    if ref.get("read") == "via" and ref.get("via") not in reg.works:
        errors.append(f"{name}: read = via needs `via` = the key of the work that was read")
    if ref.get("read") in ("direct", "via") and ref.get("locator", "missing") in ("", "missing"):
        errors.append(
            f"{name}: a {ref.get('read')} ref needs a locator (page, section or equation)"
        )
    return errors


def check_specs(reg: Register) -> list[str]:
    """Check the `work` key of the spec citations against the register."""
    best = {}
    for entry in reg.funcs.values():
        for ref in entry.get("refs", []):
            best[ref.get("work")] = max(best.get(ref.get("work"), 0), RANK.get(ref.get("read"), 0))
    errors = []
    for path in sorted((reg.root / "spec").glob("*.yaml")):
        current: dict[str, str] = {}
        for line in (*path.read_text().splitlines(), "end"):
            if line.startswith("  - ") or not line.startswith(" "):
                key = current.get("work")
                if key is not None and (
                    key not in reg.works
                    or RANK.get(current.get("read", "none"), 0) > best.get(key, 0)
                ):
                    errors.append(
                        f"{path.name}: citation work {key!r} is not in the register "
                        "or its read says more"
                    )
                current = {}
            match = re.match(r"^(?:  - |    )(work|read): (\S+)$", line)
            if match:
                current[match.group(1)] = match.group(2)
    return errors


def problems(reg: Register) -> list[str]:
    """Return every failure of the register."""
    errors = check_works(reg)
    for name, entry in reg.funcs.items():
        errors += check_entry(reg, name, entry)
    return errors + check_lists(reg) + check_specs(reg)


def check_works(reg: Register) -> list[str]:
    """Check the form of each work."""
    errors = []
    for name, work in reg.works.items():
        if (
            work.get("kind") not in WORK_KINDS
            or not work.get("authors")
            or not work.get("title")
            or "checked" not in work
        ):
            kinds = sorted(WORK_KINDS)
            errors.append(f"{name}: a work needs kind in {kinds}, authors, title, checked")
    return errors


def check_lists(reg: Register) -> list[str]:
    """Check the entries against the gap list, the first-gaps list and src/."""
    errors = []
    for name in reg.public:
        if name not in reg.funcs and name not in reg.gaps:
            errors.append(
                f"{name}: write its entry in docs/bibliography/functions.toml, or a line in {GAPS}"
            )
        complete = reg.complete(name)
        if complete and name in reg.gaps:
            errors.append(f"{name}: it is complete; remove its line from {GAPS}")
        if not complete and name in reg.funcs and name not in reg.gaps:
            errors.append(f"{name}: it is not complete; write `{name}<TAB>reason` in {GAPS}")
    for name in reg.gaps:
        if name not in reg.public:
            errors.append(f"{name}: no public function of this name in src/; remove it from {GAPS}")
        if name not in reg.first:
            errors.append(
                f"{name}: not in {FIRST}; that list only gets shorter, so do not add a name"
            )
    return errors


def read_words(ref: dict, reg: Register) -> str:
    """Write the read state of a ref in plain words."""
    state = str(ref.get("read"))
    text = WORDS.get(state, state)
    if state == "via":
        via = str(ref.get("via"))
        text += f" ({reg.works.get(via, {}).get('title', via)})"
    return text


def label(reg: Register, key: str) -> str:
    """Write the short name of a work."""
    work = reg.works.get(key, {})
    return f"{work.get('title', key)} ({work.get('kind', 'work')}, {work.get('year', 'no year')})"


def rustdoc(reg: Register, name: str) -> list[str]:
    """Write the `# References` lines of one function."""
    entry = reg.funcs[name]
    out = ["///", "/// # References", "///", f"/// - Kind: {entry['kind']}."]
    if entry.get("method"):
        out.append(f"/// - Method: `{entry['method']}`.")
    if entry.get("of"):
        out.append(f"/// - Same as `{entry['of']}`.")
    out += [
        f"/// - {label(reg, r['work'])}: {r.get('role')}, {r.get('locator')}; {read_words(r, reg)}."
        for r in entry.get("refs", [])
    ]
    out.append(
        "/// - Status: complete."
        if reg.complete(name)
        else "/// - Status: not complete; the source is not yet read (docs/missing-citations.txt)."
    )
    return out


def patch_rust(reg: Register, text: str) -> str:
    """Put the `# References` lines at the end of the doc comment of each function."""
    lines = text.split("\n")
    for index in range(len(lines) - 1, -1, -1):
        match = FN.match(lines[index])
        if not match or match.group(1) not in reg.funcs:
            continue
        end = index
        while end > 0 and lines[end - 1].startswith("#["):
            end -= 1
        start = end
        while start > 0 and lines[start - 1].startswith("///"):
            start -= 1
        doc = lines[start:end]
        if "/// # References" in doc:
            doc = doc[: max(doc.index("/// # References") - 1, 0)]
        if doc:
            lines[start:end] = [*doc, *rustdoc(reg, match.group(1))]
    return "\n".join(lines)


def patch_page(reg: Register, text: str) -> str:
    """Put a Sources line at the end of each function section of the functions page."""
    cut = text.find("\n---\n**[justanyone.com]")
    footer = text[cut + 1 :] if cut >= 0 else ""
    parts = re.split(r"(?m)^(?=#{2,3} )", text[: cut + 1] if cut >= 0 else text)
    for i, part in enumerate(parts):
        match = re.match(r"### (\w+)\n", part)
        if not match or match.group(1) not in reg.funcs:
            continue
        body = [x for x in part.rstrip("\n").split("\n") if not x.startswith("**Sources:**")]
        while body and not body[-1]:
            body.pop()
        entry = reg.funcs[match.group(1)]
        names = [str(r["work"]) for r in entry.get("refs", [])]
        what = ", ".join(label(reg, k) for k in names) or f"same as `{entry.get('of')}`"
        method = f" Method: `{entry['method']}`." if entry.get("method") else ""
        status = "complete" if reg.complete(match.group(1)) else "not complete"
        body.append(f"\n**Sources:** {what}.{method} Status: {status}.")
        parts[i] = "\n".join(body) + "\n\n"
    return "".join(parts).rstrip("\n") + "\n" + (f"\n{footer}" if footer else "")


def patch_readme(reg: Register, text: str) -> str:
    """Write the one README line with the true counts."""
    done = sum(reg.complete(n) for n in reg.public)
    line = (
        f"{BEGIN}\nSources: {done} of {len(reg.public)} public functions have a complete "
        f"source and method; {len(reg.public) - done} are in the gap list. "
        f"See [the bibliography](docs/pages/bibliography.md).\n{END}"
    )
    if BEGIN in text:
        return re.sub(
            re.escape(BEGIN) + r".*?" + re.escape(END), lambda _: line, text, flags=re.DOTALL
        )
    return text.replace("\n## Limits", f"\n{line}\n\n## Limits", 1)


def bib(reg: Register) -> str:
    """Write works.bib."""
    types = {"paper": "article", "book": "book", "report": "techreport", "web": "online"}
    out = []
    for key, work in sorted(reg.works.items()):
        fields = {"author": " and ".join(work.get("authors", [])), "title": work.get("title")}
        for field in (
            "year",
            "container",
            "volume",
            "issue",
            "pages",
            "publisher",
            "edition",
            "doi",
            "url",
        ):
            fields[{"container": "journal"}.get(field, field)] = work.get(field)
        body = ",\n".join(f"  {k} = {{{v}}}" for k, v in fields.items() if v not in (None, ""))
        out.append(f"@{types.get(str(work.get('kind')), 'misc')}{{{key},\n{body}\n}}\n")
    return "\n".join(out)


def page(reg: Register) -> str:
    """Write docs/pages/bibliography.md."""
    done = sum(reg.complete(n) for n in reg.public)
    out = [
        "# Bibliography\n",
        (
            f"{done} of {len(reg.public)} public functions are complete. "
            "The rest are listed with a reason at the end."
        ),
        (
            'A work with the read state "nobody read it" is named by the code '
            "but was not read: it proves nothing yet.\n"
        ),
    ]
    for key, work in sorted(reg.works.items()):
        uses = [
            (n, r)
            for n, e in sorted(reg.funcs.items())
            for r in e.get("refs", [])
            if r.get("work") == key
        ]
        out.extend(
            (
                f"## {key}\n",
                (
                    f"{', '.join(work.get('authors', []))}. {work.get('title')}. "
                    f"{work.get('year', '')}. Checked: {work.get('checked')}."
                ),
            )
        )
        if work.get("url"):
            out.append(f"URL: <{work['url']}>")
        out.append("\nUsed by:\n")
        out += [
            f"- `{n}`: {r.get('role')}, locator {r.get('locator')}; {read_words(r, reg)}."
            for n, r in uses
        ] or ["- no function"]
        out.append("")
    out.append("## Functions that are not complete\n")
    out += [f"- `{n}`: {why}" for n, why in sorted(reg.gaps.items())] or ["- none"]
    return "\n".join(out) + "\n"


def outputs(reg: Register) -> dict[Path, str]:
    """Return the text that each written file must have."""
    root = reg.root
    files = {
        root / "docs/bibliography/works.bib": bib(reg),
        root / "docs/pages/bibliography.md": page(reg),
    }
    for module in sorted(set(reg.public.values())):
        path = root / "src" / f"{module}.rs"
        files[path] = patch_rust(reg, path.read_text())
    for rel, patch in (("docs/pages/functions.md", patch_page), ("README.md", patch_readme)):
        if (root / rel).exists():
            files[root / rel] = patch(reg, (root / rel).read_text())
    return files


def main(argv: list[str]) -> int:
    """Run `--check` or `--write`; `--root DIR` names another repository."""
    root = Path(argv[argv.index("--root") + 1]) if "--root" in argv else BASE
    reg = Register(root)
    if "--write" in argv:
        for path, text in outputs(reg).items():
            if not path.exists() or path.read_text() != text:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
        return 0
    errors = problems(reg)
    for path, text in outputs(reg).items():
        if not path.exists() or path.read_text() != text:
            errors.append(
                f"{path.relative_to(root)}: differs from the output of --write; "
                "run python3 -I tools/bibliography.py --write"
            )
    for error in errors:
        print(f"ERROR: {error}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
