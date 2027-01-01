"""Check the form of each user page (a page with the user-page mark)."""

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MARK = "<!-- user-page -->"
NEEDED = ("README.md", "docs/pages/functions.md", "docs/pages/under-construction.md")
FOLDERS = {
    "blood": ("blood/README.md",),
    "capi": ("docs/c-api.md",),
    "wasm": ("wasm/js/README.md",),
    "python": ("python/README.md",),
    "go": ("go/README.md",),
    "ada": ("ada/README.md", "docs/ada.md"),
    "r": ("r/README.md",),
    "java": ("java/README.md",),
    "csharp": ("csharp/README.md",),
    "fortran": ("fortran/README.md",),
    "cobol": ("cobol/README.md",),
    "perl": ("perl/README.md", "docs/perl.md"),
    "matlab": ("matlab/README.md", "docs/matlab.md"),
    "excel": ("excel/README.md", "docs/excel.md"),
    "excel-xll": ("excel-xll/README.md", "docs/excel-xll.md"),
    "kotlin": ("kotlin/README.md",),
    "php": ("php/README.md",),
    "swift": ("swift/README.md",),
    "vb": ("vb/README.md",),
}
PREP = "<!-- package: in preparation -->"
LANGUAGE_PAGES = ("kotlin/README.md", "php/README.md", "swift/README.md", "vb/README.md")
PARTS = ("**Languages:**", "justanyone.com", "LICENSE-MIT", "LICENSE-APACHE")
BANNED = re.compile(r"factory-progress|\bdev-0\d\d\b|PLAN\.md|/home/")
REGISTRY_ABSENCE = re.compile(
    r"\b(?:not\s+(?:yet\s+)?(?:on|in)|not\s+published(?:\s+yet)?)\b"
    r"[^\n.]{0,100}\b(?:nuget(?:\.org)?|maven\s+central|npm|cpan|pypi|crates\.io)\b",
    re.IGNORECASE,
)


def faults(label: str, text: str) -> list[str]:
    """Return the faults of one page."""
    out = [f"{label}: missing: {part}" for part in (MARK, *PARTS) if part not in text]
    out += [f"{label}: not for a user page: {m}" for m in sorted(set(BANNED.findall(text)))]
    prose = re.sub(r"```.*?```|`[^`\n]*`", "", text, flags=re.DOTALL)
    out += [f"{label}: registry availability claim: {m}" for m in REGISTRY_ABSENCE.findall(prose)]
    if not label.startswith("docs/pages/") and "\n## Release notes" not in text:
        out.append(f"{label}: missing: ## Release notes")
    blood_link = r"^\*\*Languages:\*\*.*\[Blood\]\([^)]*blood/README\.md\)"
    if not re.search(blood_link, text, re.MULTILINE):
        out.append(f"{label}: missing Blood in Languages line")
    if label in LANGUAGE_PAGES and PREP not in text and "\n## Functions" not in text:
        out.append(f"{label}: no function text and not marked: {PREP}")
    return out


def self_test() -> None:
    """Check the rule for a page that is in preparation."""
    base = "\n".join((
        MARK, *PARTS, "**Languages:** [Blood](blood/README.md)", "\n## Release notes",
    ))
    page = "kotlin/README.md"
    assert not faults(page, base + "\n" + PREP), "a page in preparation must pass"
    assert faults(page, base), "a language page with no function text must fail"
    assert any("registry availability claim" in fault for fault in faults(
        "csharp/README.md", base + "\nThe package is not on NuGet yet.\n"
    )), "a registry availability claim must name its page"
    print("self test: ok")


def main() -> None:
    """Check the needed pages and the page of each language folder."""
    pages = list(NEEDED)
    out = []
    for folder, names in FOLDERS.items():
        if (ROOT / folder).is_dir():
            here = [name for name in names if (ROOT / name).is_file()]
            pages += here[:1]
            if not here:
                out.append(f"{names[0]}: missing: the page of {folder}/")
    for name in pages:
        path = ROOT / name
        if path.is_file():
            out += faults(name, path.read_text(encoding="utf-8"))
        else:
            out.append(f"{name}: missing")
    if out:
        sys.exit("\n".join(out))
    print(f"user pages: ok, {len(pages)} pages")


if "--self-test" in sys.argv[1:]:
    self_test()
else:
    main()
