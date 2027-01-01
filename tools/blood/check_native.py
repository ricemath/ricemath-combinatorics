"""Check the native Blood package boundary and the live test summary."""

import re
import sys
import tomllib
from pathlib import Path

MATH = [
    "exp",
    "exp2",
    "expm1",
    "ln",
    "log1p",
    "log2",
    "log10",
    "pow",
    "sin",
    "cos",
    "sin_cos",
    "tan",
    "asin",
    "acos",
    "atan",
    "atan2",
    "sinh",
    "cosh",
    "tanh",
    "cbrt",
    "hypot",
    "erf",
    "erfc",
]


def tokens(text: str) -> list[str]:
    """Discard comments, but keep quoted strings as single tokens."""
    return re.findall(
        r'"(?:\\.|[^"\\])*"|[A-Za-z_]\w*|\d+|[^\s]',
        re.sub(
            r'"(?:\\.|[^"\\])*"|//[^\n]*', lambda m: "" if m[0].startswith("//") else m[0], text
        ),
    )


def sources(root: Path) -> list[Path]:
    """List sources without opening compiler stores."""
    return sorted(p for p in root.rglob("*.blood") if ".blood" not in p.relative_to(root).parts)


def clean(text: str) -> list[str]:
    """Commas and newlines are optional manifest separators."""
    return [t for t in tokens(text) if t != ","]


def manifests(root: Path, version: str) -> list[str]:
    """Require the pinned workspace and capability-free library."""
    required = {
        root / "workspace.blood": (
            'Workspace { members: ["combinatorics", "check", "example", "bench"], '
            'toolchain: "0.0.25" }'
        ),
        root / "combinatorics/package.blood": (
            f'Package {{ name: "ricemath_combinatorics", version: "{version}", caps: [] }}'
        ),
        root / "check/package.blood": (
            'Package { name: "check", entry: "check.main", '
            'deps: [Dep { name: "ricemath_combinatorics" }], caps: [.Env, .Fs, .Stdio] }'
        ),
    }
    required[root / "example/package.blood"] = (
        'Package { name: "example", entry: "example.main", '
        'deps: [Dep { name: "ricemath_combinatorics" }], caps: [.Stdio] }'
    )
    required[root / "bench/package.blood"] = (
        'Package { name: "bench", deps: [Dep { name: "ricemath_combinatorics" }], caps: [] }'
    )
    return [
        f"{p}: invalid native manifest (version, members, capabilities or dependencies)"
        for p, wanted in required.items()
        if not p.is_file() or clean(p.read_text()) != clean(wanted)
    ]


def source_faults(p: Path, root: Path) -> list[str]:
    """Reject host boundaries and forbidden standard-library mathematics."""
    out = []
    ts = tokens(p.read_text())
    if "extern" in ts:
        out.append(f"{p}: extern is forbidden")
    if p.name == "package.blood" and any(t in ts for t in ("ffi", "allow_ffi", "allow_callbacks")):
        out.append(f"{p}: ffi is forbidden")
    if "combinatorics" not in p.relative_to(root).parts:
        return out
    code = " ".join(ts)
    test = p.stem.endswith(("_tests", "_spec")) or p.stem == "tests"
    if not test and re.search(r"\bstd \. sys \.", code):
        out.append(f"{p}: production std.sys. is forbidden")
    out.extend(
        f"{p}: forbidden math call {name}"
        for name in MATH
        if re.search(rf"\b{name}\s*(?:<[^>]*>\s*)?\(", code)
    )
    return out


def report_faults(report: Path) -> list[str]:
    """Keep the compiler report separate from user pages."""
    if not report.is_file():
        return [f"{report}: missing compiler report"]
    text = report.read_text()
    out = []
    if not text.startswith("# Blood compiler faults") or "<!-- user-page -->" in text:
        out.append(f"{report}: invalid report title or user-page marker")
    outline = [
        "Reproducer",
        "Commands",
        "Versions",
        "Expected output",
        "Actual output",
        "Workaround",
        "Notes",
    ]
    out.extend(f"{report}: missing outline {h}" for h in outline if h not in text)
    return out


def case_faults(root: Path) -> list[str]:
    """Each implemented port needs its own inventory with at least three inputs."""
    ports = set()
    aliases = {"rank": "permutation_rank", "unrank": "permutation_unrank"}
    for module in (
        "gray", "permutation", "combination", "tree", "necklace", "partition", "arithmetic"
    ):
        path = root / "combinatorics" / f"{module}.blood"
        if path.is_file():
            ports.update(
                aliases.get(n, n)
                for n in re.findall(r"\bpub\s+fn\s+(\w+)\s*[<(]", path.read_text())
            )
    inventory = root / "check/cases.blood"
    if not inventory.is_file():
        return [f"{inventory}: missing case inventory"]
    groups = re.findall(
        r'for args in "([^"\n]*)"\.split\("\|"\) \{ keys\.push\("(\w+)\\t\$args"\)',
        inventory.read_text(),
    )
    cases: dict[str, list[str]] = {}
    for group, name in groups:
        cases.setdefault(name, []).extend(group.split("|"))
    errors = [
        f"{inventory}: {name}: fewer than three cases or duplicate inputs"
        for name, values in cases.items()
        if len(values) < 3 or len(values) != len(set(values))
    ]
    expected = ports | {"Error"}
    if set(cases) != expected:
        errors.append(f"{inventory}: missing or unknown functions: {sorted(set(cases) ^ expected)}")
    return errors


def faults(root: Path, version: str) -> list[str]:
    """Name each file that violates the native package boundary."""
    return (
        manifests(root, version)
        + [e for p in sources(root) for e in source_faults(p, root)]
        + report_faults(root / "COMPILER-BUGS.md")
        + case_faults(root)
    )


def live(text: str, count: int) -> bool:
    """Require positive live execution; cached cases cannot stand in for tests."""
    pattern = r"\bpicked=(\d+) executed=(\d+) passed=(\d+) failed=0 skipped=0 refused=0\b"
    found = re.findall(pattern, text)
    return (
        count > 0
        and len(found) == 1
        and tuple(map(int, found[0])) == (count, count, count)
        and not re.search(r"\bcached=[1-9]\d*", text)
    )


def gate_faults(path: Path) -> list[str]:
    """Only the independent text-table writer may invoke Rust in the Blood step."""
    allowed = "cargo run --offline --locked --quiet --example blood_table > target/blood/table.tsv"
    errors = []
    for line in path.read_text().splitlines():
        code = line.strip()
        if code.startswith("#"):
            continue
        if re.search(r"\b(?:cargo|rustc|cc|gcc|clang|cmake|make)\b", code) and code != allowed:
            errors.append(f"{path}: foreign library build or link is forbidden")
        libraries = r"LIBRARY_PATH|LD_PRELOAD|\bcapi\b|\bffi\b|\.a\b|\.so\b|\.dll\b|\.dylib\b"
        if re.search(libraries, code):
            errors.append(f"{path}: foreign library path or link is forbidden")
    return errors


def main() -> int:
    """Check manifests or a live test summary supplied on standard input."""
    root = Path("blood")
    if sys.argv[1:] == ["--live"]:
        count = sum(
            len(re.findall(r'^\s*test\s+"', p.read_text(), re.MULTILINE)) for p in sources(root)
        )
        if not live(sys.stdin.read(), count):
            print(
                f"Blood: expected {count} live tests; "
                "cached, skipped or refused execution is forbidden"
            )
            return 1
        print(f"Blood: {count} live tests verified")
        return 0
    version = tomllib.loads(Path("Cargo.toml").read_text())["package"]["version"]
    errors = faults(root, version) + gate_faults(Path("tools/gate.d/75-blood.sh"))
    print("\n".join(errors) or "Blood native package checks: ok")
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
