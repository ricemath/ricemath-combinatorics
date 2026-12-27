"""Write tests/sverif/generated/fresh_points.tsv: oracle points that tests/fixtures/ does not hold.

Run: python3 -I tools/sverif/fresh_points.py [--upstream-src PATH] [--date YYYY-MM-DD]
The crate has integer results only, so the oracle values are exact Python integers (mpmath is
named in the first line for the record). Every object comes from the definitions in
tools/oracle/gen_fixtures.py (itertools lists, brute force). No route calls the crate.
Columns: function, args, value, upstream. The text format of args and value is the one of
tests/fixtures/values.tsv. The upstream column is `-` when no upstream code was given.
"""

import argparse
import importlib.util
import itertools
import math
import random
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "tests" / "sverif" / "generated" / "fresh_points.tsv"
FIXTURES = ROOT / "tests" / "fixtures" / "values.tsv"


def load_oracle():
    """Import the oracle generator without running it."""
    path = ROOT / "tools" / "oracle" / "gen_fixtures.py"
    spec = importlib.util.spec_from_file_location("gen_fixtures", path)
    if spec is None or spec.loader is None:
        raise ImportError(path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


ORACLE = load_oracle()
text = ORACLE.text
RNG = random.Random(20261226)
KNOWN = {
    tuple(line.split("\t")[:2]) for line in FIXTURES.read_text(encoding="utf-8").splitlines()[2:]
}
ROWS = []


def add(name, args, value, upstream="-"):
    """Keep a point unless the fixtures hold the same function and arguments."""
    joined = ";".join(text(a) for a in args)
    if (name, joined) in KNOWN or any(r[0] == name and r[1] == joined for r in ROWS):
        return
    ROWS.append((name, joined, text(value), upstream))


def random_perm(n):
    """A random permutation of range(n)."""
    p = list(range(n))
    RNG.shuffle(p)
    return p


def nth(iterable, p):
    """The place of p in the iterable."""
    for place, item in enumerate(iterable):
        if item == p:
            return place
    raise ValueError(p)


def cycle_lengths(p):
    """Cycle lengths of p by a walk, largest first."""
    seen, out = set(), []
    for i in range(len(p)):
        if i in seen:
            continue
        j, size = i, 0
        while j not in seen:
            seen.add(j)
            j, size = p[j], size + 1
        out.append(size)
    return sorted(out, reverse=True)


def growth_strings(n):
    """All restricted growth strings of length n in lexicographic order."""

    def go(prefix, top):
        if len(prefix) == n:
            yield tuple(prefix)
            return
        for v in range(top + 2):
            yield from go(prefix + [v], max(top, v))

    yield from go([], -1)


def int_partitions(n, cap=None):
    """All partitions of n in descending lexicographic order."""
    cap = n if cap is None else cap
    if n == 0:
        yield ()
        return
    for first in range(min(n, cap), 0, -1):
        for rest in int_partitions(n - first, first):
            yield (first, *rest)


def necklace_orbit_count(n, k, flip):
    """Brute force: the orbits of words under rotation (and reflection)."""
    orbits = set()
    for s in itertools.product(range(k), repeat=n):
        turns = [s[i:] + s[:i] for i in range(n)]
        if flip:
            turns += [t[::-1] for t in turns]
        orbits.add(min(turns))
    return len(orbits)


def burnside(n, k, flip):
    """Burnside count with integers only."""
    phi = lambda m: sum(1 for i in range(1, m + 1) if math.gcd(i, m) == 1)
    total = sum(phi(d) * k ** (n // d) for d in range(1, n + 1) if n % d == 0)
    if not flip:
        return total // n
    if n % 2:
        extra = n * k ** ((n + 1) // 2)
    else:
        extra = (n // 2) * (k ** (n // 2 + 1) + k ** (n // 2))
    return (total + extra) // (2 * n)


def points_perm():
    """Permutation points."""
    for n in (6, 7, 8, 9):
        for _ in range(4):
            p = random_perm(n)
            add("permutation_rank", [p], nth(itertools.permutations(range(n)), tuple(p)))
    for items in ([1, 1, 2, 2], [0, 1, 1, 2, 2], [3, 3, 3, 4, 5]):
        found = sorted(set(itertools.permutations(items)))
        add("next_permutation", [sorted(items)], "|".join(text(q) for q in found))
    for n in (5, 6, 7, 9, 11, 12):
        for _ in range(4):
            p = random_perm(n)
            add("inverse", [p], [p.index(i) for i in range(n)])
            add("inversions", [p], sum(p[i] > p[j] for i, j in itertools.combinations(range(n), 2)))
            lengths = cycle_lengths(p)
            add("cycle_type", [p], lengths)
            add("order", [p], math.lcm(*lengths))
            q = random_perm(n)
            add("compose", [p, q], [p[i] for i in q])
    points_order_shape()


def points_order_shape():
    """An order point with cycles of coprime lengths."""
    shape = [2, 3, 5, 7, 11]
    items = list(range(sum(shape)))
    perm, at = [0] * len(items), 0
    for size in shape:
        for i in range(size):
            perm[at + i] = at + (i + 1) % size
        at += size
    add("order", [perm], math.lcm(*shape))


def points_combination_gray(upstream):
    """Combination and Gray code points."""
    for n in (8, 12, 16, 20):
        for _ in range(3):
            k = RNG.randint(1, min(n, 8))
            c = tuple(sorted(RNG.sample(range(n), k)))
            add("combination_rank", [n, list(c)], nth(itertools.combinations(range(n), k), c))
    for _ in range(40):
        v = RNG.getrandbits(64)
        add("gray_encode", [v], v ^ (v >> 1), upstream_gray(upstream, v))
    for v in (2**63 + 1, 2**64 - 2, 2**32, 2**32 - 1):
        add("gray_encode", [v], v ^ (v >> 1), upstream_gray(upstream, v))


def points_partitions():
    """Set and integer partition points."""
    for n in (7, 8, 9):
        rows = list(growth_strings(n))
        for place in RNG.sample(range(len(rows)), 4):
            add("set_partition_rank", [list(rows[place])], place)
    for n in (10, 11, 12, 13):
        found = list(int_partitions(n))
        add("integer_partitions", [n], "|".join(text(p) for p in found))


def points_necklace():
    """Necklace and bracelet points."""
    for n, k in ((8, 2), (9, 2), (8, 3), (10, 2), (7, 4), (9, 3)):
        add("necklace_count", [n, k], necklace_orbit_count(n, k, False))
        add("bracelet_count", [n, k], necklace_orbit_count(n, k, True))
    for n, k in ((16, 3), (24, 5), (30, 2), (37, 7)):
        add("necklace_count", [n, k], burnside(n, k, False))
        add("bracelet_count", [n, k], burnside(n, k, True))
    for k in (2, 3, 10, 1000):
        for flip, name in ((False, "necklace_count"), (True, "bracelet_count")):
            n = 1
            while burnside(n + 1, k, flip) < 2**128:
                n += 1
            add(name, [n, k], burnside(n, k, flip))
            add(name, [n + 1, k], "OVERFLOW" if burnside(n + 1, k, flip) >= 2**128 else "?")


def points_words_trees(upstream):
    """Least rotation and Pruefer points."""
    for _ in range(30):
        n = RNG.randint(4, 9)
        word = [RNG.randrange(RNG.randint(1, 4)) for _ in range(n)]
        add("least_rotation", [word], min(range(n), key=lambda i: (word[i:] + word[:i], i)))
    for word in ([1, 2, 1, 2], [2, 1, 2, 1], [0, 0], [3, 1, 3, 1, 3, 1]):
        n = len(word)
        add("least_rotation", [word], min(range(n), key=lambda i: (word[i:] + word[:i], i)))
    for n in (6, 7, 8, 9, 12):
        for _ in range(4):
            edges = [(RNG.randrange(v), v) for v in range(1, n)]
            perm = random_perm(n)
            edges = [(perm[a], perm[b]) for a, b in edges]
            flat = list(itertools.chain.from_iterable(edges))
            add("prufer_encode", [n, flat], prufer(n, edges), upstream_prufer(upstream, n, edges))


def points_orders():
    """Orders of next_combination and next_set_partition (no random draw)."""
    for n, k in ((5, 2), (6, 3), (7, 4), (8, 1)):
        found = list(itertools.combinations(range(n), k))
        add("next_combination", [n, list(found[0])], "|".join(text(c) for c in found))
    for n in (4, 5, 6):
        found = list(growth_strings(n))
        add("next_set_partition", [list(found[0])], "|".join(text(g) for g in found))


def make_points(upstream):
    """Draw the points of every function."""
    points_perm()
    points_combination_gray(upstream)
    points_partitions()
    points_necklace()
    points_words_trees(upstream)
    points_orders()


def prufer(n, edges):
    """Remove the smallest leaf n-2 times."""
    left, code = [set(e) for e in edges], []
    while len(left) > 1:
        leaf = min(v for v in range(n) if sum(v in e for e in left) == 1)
        edge = next(e for e in left if leaf in e)
        code += list(edge - {leaf})
        left.remove(edge)
    return code


def upstream_gray(upstream, v):
    """The upstream value of gray_encode, or `-`."""
    if upstream is None:
        return "-"
    try:
        return str(int(upstream["graycode"].bin_to_gray(format(v, "064b")), 2))
    except (KeyError, ValueError, TypeError, AttributeError, IndexError):
        return "-"


def upstream_prufer(upstream, n, edges):
    """The upstream value of prufer_encode, or `-`."""
    if upstream is None:
        return "-"
    try:
        code = upstream["prufer"].Prufer(*[list(e) for e in edges]).prufer_repr
        return text(list(code))
    except (KeyError, ValueError, TypeError, AttributeError, IndexError):
        return "-"


def load_upstream(path):
    """Import the upstream modules from the given source folder, or give None."""
    if path is None:
        return None, "none"
    sys.path.insert(0, str(path))
    try:
        import sympy  # type: ignore[import-not-found]  # pyright: ignore[reportMissingImports]
        from sympy.combinatorics import graycode, prufer  # type: ignore[import-not-found]  # pyright: ignore[reportMissingImports]
    except ImportError as exc:
        print(f"SKIPPED: upstream code not importable: {exc}", file=sys.stderr)
        return None, "none"
    return {"graycode": graycode, "prufer": prufer}, f"sympy {sympy.__version__}"


def main():
    """Make the file."""
    parser = argparse.ArgumentParser()
    parser.add_argument("--upstream-src")
    parser.add_argument("--date", default=date.today().isoformat())
    args = parser.parse_args()
    import mpmath

    upstream, version = load_upstream(args.upstream_src)
    make_points(upstream)
    head = (
        f"# generator: tools/sverif/fresh_points.py {args.date} mpmath {mpmath.__version__} "
        f"upstream {version}"
    )
    lines = [head, "function\targs\tvalue\tupstream"]
    lines += ["\t".join(r) for r in ROWS]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{len(ROWS)} points written")


if __name__ == "__main__":
    main()
