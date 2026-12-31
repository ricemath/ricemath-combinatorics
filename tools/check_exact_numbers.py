# Exact numbers use integer fractions; cited marks measurements, exact-ok marks limits or constant tables.
"""Check Rust decimal literals without rounding their decimal values."""

import argparse
import re
from collections.abc import Iterator
from fractions import Fraction
from pathlib import Path

_TOKEN = re.compile(
    r'(?P<raw>(?:br|cr|r)(?P<hashes>\#*)".*?"(?P=hashes))'
    r'|(?P<string>(?:b|c)?"(?:\\.|[^"\\])*")'
    r"|(?P<char>b?'(?:\\(?:u\{[0-9a-fA-F_]+\}|x[0-9a-fA-F]{2}|.)|[^'\\\n])')"
    r'|(?P<comment>//[^\n]*)'
    r'|(?P<base>0(?:x[0-9a-fA-F_]+|o[0-7_]+|b[01_]+)(?:[ui][0-9]+|usize|isize)?)'
    r'|(?P<number>[0-9][0-9_]*(?:\.(?![.a-zA-Z_])[0-9_]*)?'
    r'(?:[eE][+-]?[0-9][0-9_]*)?(?:f32|f64|[ui][0-9]+|usize|isize)?)'
    r'|(?P<word>[a-zA-Z_][a-zA-Z_0-9]*)'
    r'|(?P<punct>\.\.=|\.\.|\S)',
    re.DOTALL,
)
_MARK = re.compile(r"^(cited|exact-ok)(-begin)?:\s*(.*)$")
_FLOAT_SUFFIX = re.compile(r"f(?:32|64)$")


def block_end(text: str, start: int) -> int:
    """Skip a block comment, including nested block comments."""
    depth = 1
    offset = start + 2
    while offset < len(text) and depth:
        pair = text[offset : offset + 2]
        if pair == "/*":
            depth += 1
            offset += 2
        elif pair == "*/":
            depth -= 1
            offset += 2
        else:
            offset += 1
    return offset


def tokens(text: str) -> Iterator[tuple[str, str, int]]:
    """Yield code tokens and line comments before the test section."""
    offset = 0
    line = 1
    while offset < len(text):
        if text[offset].isspace():
            line += text[offset] == "\n"
            offset += 1
            continue
        if text.startswith("/*", offset):
            end = block_end(text, offset)
            line += text.count("\n", offset, end)
            offset = end
            continue
        line_start = text.rfind("\n", 0, offset) + 1
        line_end = text.find("\n", offset)
        if line_end == -1:
            line_end = len(text)
        if text[line_start:line_end].strip() == "#[cfg(test)]":
            return
        match = _TOKEN.match(text, offset)
        if match is None:
            msg = f"cannot tokenize line {line}"
            raise ValueError(msg)
        kind = match.lastgroup or "punct"
        value = match.group()
        yield kind, value, line
        line += value.count("\n")
        offset = match.end()


def decimal_is_exact(literal: str) -> bool:
    """Test the reduced decimal denominator without using a float."""
    value = _FLOAT_SUFFIX.sub("", literal).replace("_", "")
    denominator = Fraction(value).denominator
    return denominator & (denominator - 1) == 0


def literal_error(path: str, line: int, literal: str) -> str:
    """Format the diagnostic for a rounded decimal literal."""
    return f"{path}:{line}: literal {literal} is not exact; use a fraction or mark"


def line_mark(comment: str, path: str, line: int) -> tuple[str, bool, list[str]]:
    """Read a mark at the start of a line comment and require its text."""
    content = comment.removeprefix("//").strip()
    match = _MARK.fullmatch(content)
    if match is None:
        return content, False, []
    errors = []
    if not match[3].strip():
        errors.append(f"{path}:{line}: mark {match[1]}{match[2] or ''} needs text")
    return match[1] + (match[2] or ""), bool(match[3].strip()), errors


def code_lines(text: str) -> tuple[dict[int, list[str]], dict[int, str]]:
    """Collect decimal tokens and real line comments by line number."""
    numbers: dict[int, list[str]] = {}
    comments: dict[int, str] = {}
    previous = ""
    for kind, value, line in tokens(text):
        if kind == "comment":
            comments[line] = value
            continue
        if kind == "number" and previous != ".":
            if "." in value or "e" in value.lower() or _FLOAT_SUFFIX.search(value):
                numbers.setdefault(line, []).append(value)
        if kind not in {"raw", "string", "char"}:
            previous = value
        else:
            previous = "literal"
    return numbers, comments


def check_text(text: str, path: str) -> list[str]:
    """Return diagnostics for unmarked, inexact decimal literals."""
    numbers, comments = code_lines(text)
    errors: list[str] = []
    active: set[str] = set()
    for line in sorted(numbers.keys() | comments.keys()):
        mark, marked, mark_errors = line_mark(comments.get(line, ""), path, line)
        errors.extend(mark_errors)
        if mark in {"cited-end", "exact-ok-end"}:
            active.discard(mark.removesuffix("-end"))
        elif marked and mark.endswith("-begin"):
            active.add(mark.removesuffix("-begin"))
        if not active and not marked:
            errors.extend(
                literal_error(path, line, literal)
                for literal in numbers.get(line, [])
                if not decimal_is_exact(literal)
            )
    return errors


def passing_cases() -> tuple[str, ...]:
    """Give each required passing form and scanner boundary cases."""
    return (
        "1.0 / 3.0",
        "0.5 + 1.5 + 0.125 + 1e3 + 1e0 + 2.0e1",
        "0.1; // cited: Smith 1990",
        "// cited-begin: Smith 1990\n0.1\n0.2\n// cited-end",
        "1e-18; // exact-ok: stop limit",
        "// exact-ok-begin: formula 4/405\n0.3\n// exact-ok-end",
        "7; 0xFF; 0b1; 0o7; 1_000; 17usize; 0xFF_u32",
        "pair.0 + pair.1.0; 1..2; 1.max(2); 3u8",
        '"0.1"; // 0.1',
        "/* 0.1 /* nested 0.2 */ 0.3 */",
        'r#"0.3"#',
        "3f64 + 2_f32 + 1_000.5",
        "#[cfg(test)]\n0.3",
        "fn f<'a>(x: &'a f64) {}",
        "'a'; '\\x30'; '\\u{30}'; b'0'; 1.0",
        'br##"0.1 // cited:"##; c"0.3"',
        '"first\n#[cfg(test)]\n0.1"; 0.5',
        "/* first\n#[cfg(test)]\n0.1 */ 0.5",
        "1..=2; 1.0..2.0; 1.0.max(2.0)",
    )


def failing_cases() -> tuple[str, ...]:
    """Give each required rejection and cases that could hide a decimal."""
    return (
        "0.1_f64", "0.1f32", "1e-7", "2.5e-3", "3.1_41", "1_000.1", "1.1e0",
        "0.1; // cited:", "0.1; // exact-ok:", "// cited-begin:",
        "// cited-begin: source\n0.1\n// cited-end\n0.1",
        "0.1; // note: cited: x",
        "// exact-ok-begin:",
        "// exact-ok-begin: formula\n0.1\n// exact-ok-end\n0.1",
        '"// cited: source"; 0.1',
        "/* // cited: source */ 0.1",
        'r#"// cited: source"#; 0.1',
        "fn f<'a>(x: &'a f64) { let y = 0.1; }",
        "1..2; 0.1", "pair.0; 0.1", "1.max(2); 0.1",
    )


def self_test() -> None:
    """Check all specified forms and the exact rejection diagnostic."""
    expected = literal_error("case.rs", 2, "0.3333333333333333")
    errors = check_text("fn f() {\n let x = 0.3333333333333333;\n}", "case.rs")
    if errors != [expected]:
        msg = f"expected {expected!r}, got {errors!r}"
        raise AssertionError(msg)
    for case in passing_cases():
        errors = check_text(case, "case.rs")
        if errors:
            msg = f"passing case {case!r}: {errors!r}"
            raise AssertionError(msg)
    for case in failing_cases():
        if not check_text(case, "case.rs"):
            msg = f"failing case accepted: {case!r}"
            raise AssertionError(msg)
    print("check_exact_numbers self-test: ok")


def check_scope(scope: Path) -> list[str]:
    """Check every scope path and reject missing files."""
    errors: list[str] = []
    for entry in scope.read_text(encoding="utf-8").splitlines():
        if not entry.strip():
            continue
        path = Path(entry)
        if not path.is_file():
            errors.append(f"{entry}: scope path is not a file")
        else:
            errors.extend(check_text(path.read_text(encoding="utf-8"), entry))
    return errors


def main() -> int:
    """Run the in-memory self-test or the repository scope check."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    try:
        errors = check_scope(Path("tools/exact_scope.txt"))
    except (OSError, ValueError) as error:
        print(f"check_exact_numbers: {error}")
        return 1
    if errors:
        print("\n".join(errors))
        return 1
    print("check_exact_numbers: ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
