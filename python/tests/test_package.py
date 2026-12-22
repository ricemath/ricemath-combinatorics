"""Check the Python API against the Rust exports and generated fixtures."""

import concurrent.futures
import doctest
import inspect
from pathlib import Path
import re
import unittest
from typing import get_type_hints

import pyrmathcombinatorics as rc

ROOT = Path(__file__).resolve().parents[2]


def numbers(text: str) -> list[int]:
    """Read a fixture list without changing its values."""
    return [int(item) for item in text.split(',')] if text else []


class PackageTests(unittest.TestCase):
    """Prove the public API, fixture results and error contract."""

    def test_coverage(self) -> None:
        """Every Rust export has a typed Python function with documentation."""
        found = 0
        for path in (ROOT / 'src').glob('*.rs'):
            for name in re.findall(r'^pub (?:const )?fn (\w+)', path.read_text(), re.M):
                function = getattr(rc, name)
                self.assertTrue(callable(function), name)
                hints = get_type_hints(function)
                self.assertIn('return', hints, name)
                for parameter in inspect.signature(function).parameters:
                    self.assertIn(parameter, hints, name)
                self.assertIn('>>>', function.__doc__ or '', name)
                found += 1
        self.assertEqual(found, 24)
        self.assertEqual(doctest.testmod(rc).failed, 0)

    def test_fixtures(self) -> None:
        """Replay every generated row, including inverse operations and walks."""
        checked = 0
        for line in (ROOT / 'tests/fixtures/values.tsv').read_text().splitlines()[2:]:
            function, args, error, value, _scale = line.split('\t')
            self.assertEqual(error, '')
            with self.subTest(function=function, args=args):
                got = self.replay(function, args, value)
                self.assertEqual(got, value)
                checked += 1
        self.assertGreater(checked, 1000)

    def replay(self, function: str, args: str, value: str) -> str:
        """Dispatch fixture formats to the Python value API."""
        if function in {'permutation_rank', 'set_partition_rank'}:
            items = numbers(args)
            ranker, unranker = ((rc.rank, rc.unrank) if function == 'permutation_rank'
                               else (rc.set_partition_rank, rc.set_partition_unrank))
            self.assertEqual(unranker(int(value), len(items)), items)
            return str(ranker(items))
        if function == 'combination_rank':
            n, items = args.split(';')
            self.assertEqual(rc.combination_unrank(int(n), int(value), len(numbers(items))),
                             numbers(items))
            return str(rc.combination_rank(int(n), numbers(items)))
        if function == 'compose':
            p, q = args.split(';')
            return ','.join(map(str, rc.compose(numbers(p), numbers(q))))
        if function in {'necklace_count', 'bracelet_count'}:
            return str(getattr(rc, function)(*map(int, args.split(';'))))
        if function == 'gray_encode':
            result = rc.gray_encode(int(args))
            self.assertEqual(rc.gray_decode(result), int(args))
            return str(result)
        if function in {'next_permutation', 'integer_partitions', 'necklaces'}:
            if function == 'next_permutation':
                walk = rc.permutations(sorted(numbers(args)))
            elif function == 'integer_partitions':
                walk = rc.integer_partitions([int(args)])
            else:
                n, k = map(int, args.split(';'))
                walk = rc.necklaces(k, [0] * n)
            return '|'.join(','.join(map(str, items)) for items in walk)
        if function == 'prufer_encode':
            n, edges = args.split(';')
            result = rc.prufer_encode(int(n), numbers(edges))
            def normalized(items: list[int]) -> list[list[int]]:
                return sorted(sorted(items[i:i + 2]) for i in range(0, len(items), 2))
            self.assertEqual(normalized(rc.prufer_decode(result)), normalized(numbers(edges)))
            return ','.join(map(str, result))
        result = getattr(rc, function)(numbers(args))
        return ','.join(map(str, result)) if isinstance(result, list) else str(result)

    def test_errors(self) -> None:
        """Rejected Rust inputs retain the error kind, name and reason."""
        for function, args, kind, name in [
            (rc.rank, ([0, 0, 1],), 'invalid_input', 'permutation'),
            (rc.combination_rank, (3, [2, 1]), 'invalid_input', 'items'),
            (rc.set_partition_rank, ([0, 2],), 'invalid_input', 'growth'),
            (rc.compose, ([0, 1], [0]), 'length', 'q'),
            (rc.unrank, (0, 35), 'overflow', 'permutation_unrank'),
            (rc.gray_encode, (-1,), 'invalid_input', 'value'),
            (rc.gray_encode, (1 << 64,), 'invalid_input', 'value'),
            (rc.rank, ([1.5],), 'invalid_input', 'permutation'),
        ]:
            with self.subTest(name=name, kind=kind), self.assertRaises(rc.CombinatoricsError) as ctx:
                function(*args)
            self.assertEqual(ctx.exception.kind, kind)
            self.assertEqual(ctx.exception.name, name)
            self.assertTrue(ctx.exception.reason)
            self.assertIsInstance(ctx.exception, OverflowError if kind == 'overflow' else ValueError)

    def test_threads(self) -> None:
        """Four threads replay the full fixture set with independent buffers."""
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            for result in pool.map(lambda _: self.test_fixtures(), range(4)):
                self.assertIsNone(result)

    def test_walks_and_boundaries(self) -> None:
        """Walks terminate, inputs stay unchanged and wide values remain exact."""
        self.assertEqual(list(rc.combinations(4, [0, 1]))[-1], [2, 3])
        self.assertEqual(list(rc.set_partitions([0, 0, 0]))[-1], [0, 1, 2])
        self.assertIsNone(rc.next_permutation([]))
        self.assertEqual(rc.unrank(0, 0), [])
        self.assertEqual(rc.prufer_decode([]), [0, 1])
        items = [0, 1, 2]
        self.assertEqual(rc.next_permutation(items), [0, 2, 1])
        self.assertEqual(items, [0, 1, 2])
        self.assertTrue(rc.is_even(items))
        self.assertFalse(rc.is_even([1, 0, 2]))
        self.assertEqual(rc.gray_decode(rc.gray_encode((1 << 64) - 1)), (1 << 64) - 1)
        self.assertGreater(rc.rank(list(reversed(range(30)))), 1 << 64)


if __name__ == '__main__':
    unittest.main()
