"""Write tests/fixtures/values.tsv and its MANIFEST: python3 -I tools/oracle/gen_fixtures.py.

The generator lists every object with Python `itertools` and takes its place in the sorted list.
It uses no ranking formula.
Columns: function, args, error, value, scale. Arguments are separated by a semicolon and list
items by a comma. No route calls the crate.
"""

import hashlib
import itertools
import math
import platform
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / "fixtures" / "values.tsv"
ROWS: list[str] = []


def text(value: object) -> str:
    """Give the text of an argument: a list becomes items with commas."""
    if isinstance(value, (list, tuple)):
        return ",".join(text(v) for v in value)
    if isinstance(value, float):
        return repr(value)
    return str(value)


def row(name: str, args: list[object], value: object, *, error: str = "", scale: str = "") -> None:
    """Add one fixture row."""
    joined = ";".join(text(a) for a in args)
    ROWS.append("\t".join([name, joined, error, text(value), scale]))


def permutations() -> None:
    """List all permutations with itertools; the place in the list is the rank."""
    for n in range(6):
        for place, p in enumerate(itertools.permutations(range(n))):
            row("permutation_rank", [list(p)], place)
    for n in (20, 34):
        last = math.factorial(n) - 1
        row("permutation_rank", [list(range(n))], 0)
        row("permutation_rank", [list(range(n))[::-1]], last)
    for items in ([1, 1, 2, 3], [0, 0, 1, 1, 1], [2, 2]):
        found = sorted(set(itertools.permutations(items)))
        row("next_permutation", [sorted(items)], "|".join(text(p) for p in found))


def arithmetic() -> None:
    """Use the definitions: maps, inversions, and the orbit of each point."""
    pool = [list(p) for n in range(1, 5) for p in itertools.permutations(range(n))]
    pool += [[3, 0, 5, 1, 4, 2, 7, 6], [1, 2, 3, 4, 0, 6, 5], [1, 2, 0, 4, 3, 6, 7, 8, 9, 5]]
    for p in pool:
        n = len(p)
        row("inverse", [p], [p.index(i) for i in range(n)])
        pairs = itertools.combinations(range(n), 2)
        row("inversions", [p], sum(p[i] > p[j] for i, j in pairs))
        cycles = set()
        for i in range(n):
            orbit, j = [i], p[i]
            while j != i:
                orbit.append(j)
                j = p[j]
            cycles.add(frozenset(orbit))
        lengths = sorted((len(c) for c in cycles), reverse=True)
        row("cycle_type", [p], lengths)
        row("order", [p], math.lcm(*lengths))
        for q in pool[:: max(1, len(pool) // 9)]:
            if len(q) == n:
                row("compose", [p, q], [p[i] for i in q])


def gray_encode(value: int) -> int:
    """Binary reflected Gray code: bit i is bit i of value xor bit i+1 of value."""
    return sum((((value >> i) ^ (value >> (i + 1))) & 1) << i for i in range(64))


def gray_decode(code: int) -> int:
    """Invert the Gray code: bit i of the value is the xor of the bits of code from i upward."""
    return sum((sum((code >> j) & 1 for j in range(i, 64)) & 1) << i for i in range(64))


def combinations() -> None:
    """List subsets with itertools; the place in the list is the rank."""
    for n in range(8):
        for k in range(n + 1):
            for place, c in enumerate(itertools.combinations(range(n), k)):
                row("combination_rank", [n, list(c)], place)
    row("combination_rank", [100, list(range(90, 100))], math.comb(100, 10) - 1)
    for value in [*range(65), 2**63, 2**64 - 1]:
        row("gray_encode", [value], gray_encode(value))


def partitions() -> None:
    """Filter all strings by the definition of a restricted growth string."""
    for n in range(1, 7):
        good = [
            s
            for s in itertools.product(range(n), repeat=n)
            if all(s[i] <= max(s[:i], default=-1) + 1 for i in range(n))
        ]
        for place, s in enumerate(good):
            row("set_partition_rank", [list(s)], place)
    for n in range(1, 13):
        found = {
            tuple(sorted(c, reverse=True))
            for k in range(1, n + 1)
            for c in itertools.combinations_with_replacement(range(1, n + 1), k)
            if n <= 9 and sum(c) == n
        }
        if found:
            ordered = sorted(found, reverse=True)
            row("integer_partitions", [n], "|".join(text(p) for p in ordered))


def necklaces() -> None:
    """Group all strings by rotation, and by rotation and reflection."""
    for k in range(1, 4):
        for n in range(1, 8):
            turns = {
                s: [s[i:] + s[:i] for i in range(n)] for s in itertools.product(range(k), repeat=n)
            }
            rings = sorted({min(t) for t in turns.values()})
            row("necklace_count", [n, k], len(rings))
            both = {min(t + [x[::-1] for x in t]) for t in turns.values()}
            row("bracelet_count", [n, k], len(both))
            if n <= 5:
                row("necklaces", [n, k], "|".join(text(r) for r in rings))
    for s in ([2, 1, 0, 1], [0, 0, 0], [1, 0, 1, 0], [3, 1, 2, 1, 1, 2], [0, 1, 0, 0, 1]):
        row("least_rotation", [s], min(range(len(s)), key=lambda i: (s[i:] + s[:i], i)))


def trees() -> None:
    """Remove the smallest leaf again and again: the definition of a Pruefer code."""
    for n in range(3, 6):
        pairs = list(itertools.combinations(range(n), 2))
        for edges in itertools.combinations(pairs, n - 1):
            seen, grew = {0}, True
            while grew:
                more = {v for e in edges if seen & set(e) for v in e} - seen
                grew = bool(more)
                seen |= more
            if len(seen) < n:
                continue
            left, code = [set(e) for e in edges], []
            while len(left) > 1:
                leaf = min(v for v in range(n) if sum(v in e for e in left) == 1)
                edge = next(e for e in left if leaf in e)
                code += list(edge - {leaf})
                left.remove(edge)
            row("prufer_encode", [n, [v for e in edges for v in e]], code)


GROUPS = (permutations, arithmetic, combinations, partitions, necklaces, trees)


def main() -> None:
    """Make every group of rows and write the two files."""
    for group in GROUPS:
        group()
    made_with = f"Python {platform.python_version()}"
    head = [
        f"# generator: tools/oracle/gen_fixtures.py ({made_with})",
        "function\targs\terror\tvalue\tscale",
    ]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(head + ROWS) + "\n", encoding="utf-8")
    lines = ["# sha256, data rows, file"]
    for path, count in ((OUT, len(ROWS)), (Path(__file__).resolve(), 0)):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{digest} {count} {path.relative_to(ROOT)}")
    (OUT.parent / "MANIFEST").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
