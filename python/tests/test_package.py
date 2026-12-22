"""Check the Python API against the Rust exports and generated fixtures."""

import concurrent.futures
import doctest
import inspect
import re
import unittest
from pathlib import Path
from typing import TYPE_CHECKING, cast, get_type_hints

import pyrmathcombinatorics as rc

if TYPE_CHECKING:
    from collections.abc import Callable

ROOT = Path(__file__).resolve().parents[2]


def numbers(text: str) -> list[int]:
    """Read a fixture list without changing its values."""
    return [int(item) for item in text.split(",")] if text else []


class PackageTests(unittest.TestCase):
    """Prove the public API, fixture results and error contract."""

    def test_coverage(self) -> None:
        """Every Rust export has a typed Python function with documentation."""
        found = 0
        for path in (ROOT / "src").glob("*.rs"):
            for name in re.findall(r"^pub (?:const )?fn (\w+)", path.read_text(), re.MULTILINE):
                function = getattr(rc, name)
                assert callable(function), name
                assert name in rc.__all__, name
                hints = get_type_hints(function)
                assert "return" in hints, name
                for parameter in inspect.signature(function).parameters:
                    assert parameter in hints, name
                assert "Units: dimensionless." in (function.__doc__ or ""), name
                assert ">>>" in (function.__doc__ or ""), name
                found += 1
        assert found == 24
        assert doctest.testmod(rc, verbose=False).failed == 0

    def test_exports(self) -> None:
        """Public exports include the Rust API and compatibility aliases."""
        assert rc.permutation_rank is rc.rank
        assert rc.permutation_unrank is rc.unrank
        for name in ("inverse", "inversions", "cycle_type", "order", "bracelet_count"):
            assert name in rc.__all__
        for name in rc.__all__:
            assert callable(getattr(rc, name)), name

    def test_fixtures(self) -> None:
        """Replay every generated row, including inverse operations and walks."""
        checked = 0
        for line in (ROOT / "tests/fixtures/values.tsv").read_text().splitlines()[2:]:
            function, args, error, value, _scale = line.split("\t")
            assert error == ""
            with self.subTest(function=function, args=args):
                got = self.replay(function, args, value)
                assert got == value
                checked += 1
        assert checked > 1000

    def replay(self, function: str, args: str, value: str) -> str:
        """Dispatch fixture formats to the Python value API."""
        if function in {"permutation_rank", "set_partition_rank"}:
            items = numbers(args)
            ranker, unranker = (
                (rc.rank, rc.unrank)
                if function == "permutation_rank"
                else (rc.set_partition_rank, rc.set_partition_unrank)
            )
            assert unranker(int(value), len(items)) == items
            return str(ranker(items))
        if function == "combination_rank":
            n, items = args.split(";")
            assert rc.combination_unrank(int(n), int(value), len(numbers(items))) == numbers(items)
            return str(rc.combination_rank(int(n), numbers(items)))
        if function == "prufer_encode":
            return self.replay_tree(args)
        return self.replay_other(function, args)

    def replay_other(self, function: str, args: str) -> str:
        """Replay walks, Gray codes, products and counts."""
        if function == "compose":
            p, q = args.split(";")
            return ",".join(map(str, rc.compose(numbers(p), numbers(q))))
        if function in {"necklace_count", "bracelet_count"}:
            return str(getattr(rc, function)(*map(int, args.split(";"))))
        if function == "gray_encode":
            result = rc.gray_encode(int(args))
            assert rc.gray_decode(result) == int(args)
            return str(result)
        if function in {"next_permutation", "integer_partitions", "necklaces"}:
            if function == "next_permutation":
                walk = rc.permutations(sorted(numbers(args)))
            elif function == "integer_partitions":
                walk = rc.integer_partitions([int(args)])
            else:
                n, k = map(int, args.split(";"))
                walk = rc.necklaces(k, [0] * n)
            return "|".join(",".join(map(str, items)) for items in walk)
        result = getattr(rc, function)(numbers(args))
        return ",".join(map(str, result)) if isinstance(result, list) else str(result)

    def replay_tree(self, args: str) -> str:
        """Check a tree code and its inverse edges."""
        n, edges = args.split(";")
        result = rc.prufer_encode(int(n), numbers(edges))

        def normalized(items: list[int]) -> list[list[int]]:
            return sorted(sorted(items[i : i + 2]) for i in range(0, len(items), 2))

        assert normalized(rc.prufer_decode(result)) == normalized(numbers(edges))
        return ",".join(map(str, result))

    def test_errors(self) -> None:
        """Rejected Rust inputs retain the error kind, name and reason."""
        cases: tuple[tuple[Callable[[], object], str, str], ...] = (
            (lambda: rc.rank([0, 0, 1]), "invalid_input", "permutation"),
            (lambda: rc.combination_rank(3, [2, 1]), "invalid_input", "items"),
            (lambda: rc.set_partition_rank([0, 2]), "invalid_input", "growth"),
            (lambda: rc.compose([0, 1], [0]), "length", "q"),
            (lambda: rc.necklace_count(256, 2), "overflow", "necklace_count"),
            (lambda: rc.gray_encode(-1), "invalid_input", "value"),
            (lambda: rc.gray_encode(1 << 64), "invalid_input", "value"),
            (lambda: rc.gray_decode(-1), "invalid_input", "code"),
            (lambda: rc.gray_decode(1 << 64), "invalid_input", "code"),
            # The cast lets this test pass a bad element to the runtime validator.
            (lambda: rc.rank(cast("list[int]", [1.5])), "invalid_input", "permutation"),
        )
        for function, kind, name in cases:
            with self.subTest(name=name, kind=kind):
                try:
                    function()
                except rc.CombinatoricsError as error:
                    caught = error
                else:
                    message = "expected a structured error"
                    raise AssertionError(message)
                assert caught.kind == kind
                assert caught.name == name
                assert caught.reason
                assert isinstance(caught, OverflowError if kind == "overflow" else ValueError)

    def test_threads(self) -> None:
        """Four threads replay the full fixture set with independent buffers."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            for result in pool.map(self.replay_thread, range(4)):
                assert result is None

    def replay_thread(self, index: int) -> None:
        """Replay valid and invalid calls with a separate test case in each thread."""
        del index
        case = PackageTests("test_fixtures")
        case.test_fixtures()
        case.test_errors()

    def test_walks_and_boundaries(self) -> None:
        """Walks terminate, inputs stay unchanged and wide values remain exact."""
        assert list(rc.combinations(4, [0, 1]))[-1] == [2, 3]
        assert list(rc.set_partitions([0, 0, 0]))[-1] == [0, 1, 2]
        assert rc.next_permutation([]) is None
        assert rc.next_combination(0, []) is None
        assert rc.next_set_partition([]) is None
        assert rc.next_integer_partition([]) is None
        assert rc.next_integer_partition([2, 1, 1]) == [1, 1, 1, 1]
        assert rc.least_rotation([]) == 0
        assert list(rc.necklaces(2, [])) == [[]]
        iterator = rc.permutations([0, 1, 2])
        first = next(iterator)
        first[0] = 99
        assert next(iterator) == [0, 2, 1]
        assert rc.unrank(0, 0) == []
        assert rc.prufer_decode([]) == [0, 1]
        items = [0, 1, 2]
        assert rc.next_permutation(items) == [0, 2, 1]
        assert items == [0, 1, 2]
        assert rc.is_even(items)
        assert not rc.is_even([1, 0, 2])
        assert rc.gray_decode(rc.gray_encode((1 << 64) - 1)) == (1 << 64) - 1
        assert rc.rank(list(reversed(range(30)))) > 1 << 64


if __name__ == "__main__":
    unittest.main()
