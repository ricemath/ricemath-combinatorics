"""Check the native Blood package boundary and the live test summary."""

import re
import sys
import tomllib
from pathlib import Path

MATH = "exp exp2 expm1 ln log1p log2 log10 pow sin cos sin_cos tan asin acos atan atan2 sinh cosh tanh cbrt hypot erf erfc".split()


def tokens(text: str) -> list[str]:
    """Discard comments, but keep quoted strings as single tokens."""
    return re.findall(r'"(?:\\.|[^"\\])*"|[A-Za-z_]\w*|\d+|[^\s]', re.sub(r'"(?:\\.|[^"\\])*"|//[^\n]*', lambda m: "" if m[0].startswith("//") else m[0], text))


def sources(root: Path) -> list[Path]:
    """List sources without opening compiler stores."""
    return sorted(p for p in root.rglob("*.blood") if ".blood" not in p.relative_to(root).parts)


def faults(root: Path, version: str) -> list[str]:
    """Name every source that violates the native package boundary."""
    out = []
    required = {
        root / "workspace.blood": 'Workspace { members: ["combinatorics", "check"], toolchain: "0.0.25" }',
        root / "combinatorics/package.blood": f'Package {{ name: "ricemath_combinatorics", version: "{version}", caps: [] }}',
        root / "check/package.blood": 'Package { name: "check", entry: "check.main", deps: [Dep { name: "ricemath_combinatorics" }], caps: [.Env, .Fs, .Stdio] }',
    }
    for p, wanted in required.items():
        # Commas and newlines are optional separators in Blood manifests.
        clean = lambda s: [t for t in tokens(s) if t != ","]
        if not p.is_file() or clean(p.read_text()) != clean(wanted):
            out.append(f"{p}: invalid native manifest (version, members, capabilities or dependencies)")
    for p in sources(root):
        ts = tokens(p.read_text())
        if "extern" in ts:
            out.append(f"{p}: extern is forbidden")
        if p.name == "package.blood" and any(t in ts for t in ("ffi", "allow_ffi", "allow_callbacks")):
            out.append(f"{p}: ffi is forbidden")
        if "combinatorics" not in p.relative_to(root).parts:
            continue
        code = " ".join(ts)
        test = p.stem.endswith(("_tests", "_spec")) or p.stem == "tests"
        if not test and re.search(r"\bstd \. sys \.", code):
            out.append(f"{p}: production std.sys. is forbidden")
        for name in MATH:
            if re.search(rf"\b{name}\s*(?:<[^>]*>\s*)?\(", code):
                out.append(f"{p}: forbidden math call {name}")
    report = root / "COMPILER-BUGS.md"
    if not report.is_file():
        out.append(f"{report}: missing compiler report")
    else:
        text = report.read_text()
        if not text.startswith("# Blood compiler faults") or "<!-- user-page -->" in text:
            out.append(f"{report}: invalid report title or user-page marker")
        for heading in ("Reproducer", "Commands", "Versions", "Expected output", "Actual output", "Workaround", "Notes"):
            if heading not in text:
                out.append(f"{report}: missing outline {heading}")
    return out


def live(text: str, count: int) -> bool:
    """Require positive live execution; cached cases cannot stand in for tests."""
    pattern = r"\bpicked=(\d+) executed=(\d+) passed=(\d+) failed=0 skipped=0 refused=0\b"
    found = re.findall(pattern, text)
    return count > 0 and len(found) == 1 and tuple(map(int, found[0])) == (count, count, count) and not re.search(r"\bcached=[1-9]\d*", text)


def main() -> int:
    """Check manifests or a live test summary supplied on standard input."""
    root = Path("blood")
    if sys.argv[1:] == ["--live"]:
        count = sum(len(re.findall(r'^\s*test\s+"', p.read_text(), re.M)) for p in sources(root))
        if not live(sys.stdin.read(), count):
            print(f"Blood: expected {count} live tests; cached, skipped or refused execution is forbidden")
            return 1
        print(f"Blood: {count} live tests verified")
        return 0
    version = tomllib.loads(Path("Cargo.toml").read_text())["package"]["version"]
    errors = faults(root, version)
    print("\n".join(errors) or "Blood native package checks: ok")
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
