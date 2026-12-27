"""Exact combinatorial functions over the bundled C library.

All counts, ranks, labels and positions are dimensionless integers. Lists are
copied at the boundary. No function changes a caller's list. A next function
returns None at the end. Invalid inputs raise CombinatoricsError; arithmetic
overflow raises CombinatoricsOverflowError.

Name asymmetry: `rank` and `permutation_rank` are the same function. `rank` is the
permutation rank; `permutation_rank` is its alias. The other kinds have no short
name (`combination_rank`, `set_partition_rank`).
"""

import ctypes as c
import sys
from collections.abc import Callable, Iterator, Sequence
from pathlib import Path
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from ctypes import _CData

__all__ = [
    "CombinatoricsError",
    "CombinatoricsOverflowError",
    "bracelet_count",
    "combination_rank",
    "combination_unrank",
    "combinations",
    "compose",
    "cycle_type",
    "gray_decode",
    "gray_encode",
    "integer_partitions",
    "inverse",
    "inversions",
    "is_even",
    "least_rotation",
    "necklace_count",
    "necklaces",
    "next_combination",
    "next_integer_partition",
    "next_necklace",
    "next_permutation",
    "next_set_partition",
    "order",
    "permutation_rank",
    "permutation_unrank",
    "permutations",
    "prufer_decode",
    "prufer_encode",
    "rank",
    "set_partition_rank",
    "set_partition_unrank",
    "set_partitions",
    "unrank",
]


class CombinatoricsError(ValueError):
    """An input error with the C library's kind, argument name and reason."""

    def __init__(self, kind: str, name: str, reason: str) -> None:
        """Keep the structured error fields and a readable message."""
        super().__init__(f"{name}: {reason}")
        self.kind = kind
        self.name = name
        self.reason = reason


class CombinatoricsOverflowError(CombinatoricsError, OverflowError):
    """An exact result or intermediate value exceeds the Rust integer type."""


class _Wide(c.Structure):
    lo: int
    hi: int

    _fields_ = [("lo", c.c_uint64), ("hi", c.c_uint64)]


class _Detail(c.Structure):
    kind: int
    name: bytes
    reason: bytes

    _fields_ = [("kind", c.c_int32), ("name", c.c_char * 32), ("reason", c.c_char * 96)]


_SUFFIX = ".dll" if sys.platform == "win32" else ".dylib" if sys.platform == "darwin" else ".so"
_PREFIX = "" if sys.platform == "win32" else "lib"
_lib = c.CDLL(str(Path(__file__).with_name(f"{_PREFIX}ricemath_combinatorics_capi{_SUFFIX}")))
_S = c.c_size_t
_U = c.c_uint64
_I = c.c_int32
_SP = c.POINTER(_S)
_UP = c.POINTER(_U)
_IP = c.POINTER(_I)
_WP = c.POINTER(_Wide)
_SIGNATURES: "dict[str, list[type[_CData]]]" = {
    "permutation_rank": [_SP, _S, _WP],
    "permutation_unrank": [_Wide, _SP, _S],
    "next_permutation": [_UP, _S, _IP],
    "inverse": [_SP, _S, _SP, _S],
    "compose": [_SP, _S, _SP, _S, _SP, _S],
    "inversions": [_SP, _S, _UP],
    "is_even": [_SP, _S, _IP],
    "cycle_type": [_SP, _S, _SP, _S, _SP],
    "order": [_SP, _S, _WP],
    "combination_rank": [_S, _SP, _S, _WP],
    "combination_unrank": [_S, _Wide, _SP, _S],
    "next_combination": [_S, _SP, _S, _IP],
    "gray_encode": [_U, _UP],
    "gray_decode": [_U, _UP],
    "set_partition_rank": [_SP, _S, _WP],
    "set_partition_unrank": [_Wide, _SP, _S],
    "next_set_partition": [_SP, _S, _IP],
    "next_integer_partition": [_SP, _S, _S, _SP, _IP],
    "least_rotation": [_UP, _S, _SP],
    "next_necklace": [_S, _SP, _S, _IP],
    "necklace_count": [_S, _S, _WP],
    "bracelet_count": [_S, _S, _WP],
    "prufer_encode": [_S, _SP, _S, _SP, _S, _SP, _S],
    "prufer_decode": [_SP, _S, _SP, _S, _SP, _S],
}
_FUNCTIONS = {
    name: c.CFUNCTYPE(_I, *signature, c.POINTER(_Detail))(
        (f"rm_combinatorics_{name}", _lib),
    )
    for name, signature in _SIGNATURES.items()
}


def _call(function: str, *args: object) -> None:
    detail = _Detail()
    status = _FUNCTIONS[function](*args, c.byref(detail))
    if status:
        kind = ("ok", "invalid_input", "length", "overflow", "null_pointer", "internal")[status]
        error = CombinatoricsOverflowError if status == 3 else CombinatoricsError
        raise error(kind, detail.name.decode(), detail.reason.decode())


def _integer(name: str, value: int, bits: int = c.sizeof(_S) * 8) -> int:
    if not isinstance(value, int) or isinstance(value, bool) or not 0 <= value < 1 << bits:
        msg = "invalid_input"
        raise CombinatoricsError(msg, name, f"must be an unsigned {bits}-bit integer")
    return value


def _array(name: str, values: Sequence[int]) -> c.Array[c.c_size_t]:
    return (_S * len(values))(*(_integer(name, item) for item in values))


def _words(name: str, values: Sequence[int]) -> c.Array[c.c_uint64]:
    return (_U * len(values))(*(_integer(name, item, 64) for item in values))


def _wide(value: int) -> _Wide:
    value = _integer("rank", value, 128)
    return _Wide(value & ((1 << 64) - 1), value >> 64)


def _rank(function: str, name: str, items: Sequence[int], *prefix: int) -> int:
    data, out = _array(name, items), _Wide()
    _call(function, *prefix, data, len(data), c.byref(out))
    return (out.hi << 64) | out.lo


def rank(permutation: Sequence[int]) -> int:
    """Return the zero-based lexicographic rank. Invalid permutations raise an error.

    Units: dimensionless.

    >>> rank([2, 0, 1])
    4
    """
    return _rank("permutation_rank", "permutation", permutation)


def unrank(rank: int, n: int) -> list[int]:
    """Return the permutation of n labels at rank. Bad ranks and overflow raise errors.

    Units: dimensionless.

    >>> unrank(4, 3)
    [2, 0, 1]
    """
    out = (_S * _integer("n", n))()
    _call("permutation_unrank", _wide(rank), out, n)
    return list(out)


permutation_rank = rank
permutation_unrank = unrank


def inverse(p: Sequence[int]) -> list[int]:
    """Return the inverse permutation. Invalid permutations raise an error.

    Units: dimensionless.

    >>> inverse([2, 0, 1])
    [1, 2, 0]
    """
    data, out = _array("p", p), (_S * len(p))()
    _call("inverse", data, len(data), out, len(out))
    return list(out)


def compose(p: Sequence[int], q: Sequence[int]) -> list[int]:
    """Return p[q[i]] for each index. Invalid permutations or lengths raise errors.

    Units: dimensionless.

    >>> compose([1, 0], [1, 0])
    [0, 1]
    """
    left, right, out = _array("p", p), _array("q", q), (_S * len(p))()
    _call("compose", left, len(left), right, len(right), out, len(out))
    return list(out)


def inversions(p: Sequence[int]) -> int:
    """Count inverted label pairs. Invalid permutations and overflow raise errors.

    Units: dimensionless.

    >>> inversions([2, 0, 1])
    2
    """
    data, out = _array("p", p), _U()
    _call("inversions", data, len(data), c.byref(out))
    return out.value


def is_even(p: Sequence[int]) -> bool:
    """Test for an even inversion count. Invalid permutations raise an error.

    Units: dimensionless.

    >>> is_even([2, 0, 1])
    True
    """
    data, out = _array("p", p), _I()
    _call("is_even", data, len(data), c.byref(out))
    return bool(out.value)


def cycle_type(p: Sequence[int]) -> list[int]:
    """Return cycle lengths, largest first. Invalid permutations raise an error.

    Units: dimensionless.

    >>> cycle_type([1, 0, 2])
    [2, 1]
    """
    data, out, count = _array("p", p), (_S * len(p))(), _S()
    _call("cycle_type", data, len(data), out, len(out), c.byref(count))
    return list(out)[: count.value]


def order(p: Sequence[int]) -> int:
    """Return the least positive power that is the identity. Bad inputs or overflow raise errors.

    Units: dimensionless.

    >>> order([1, 0, 2])
    2
    """
    return _rank("order", "p", p)


def combination_rank(n: int, items: Sequence[int]) -> int:
    """Rank an increasing subset of 0..n. Invalid labels or overflow raise errors.

    Units: dimensionless.

    >>> combination_rank(4, [0, 2])
    1
    """
    return _rank("combination_rank", "items", items, _integer("n", n))


def combination_unrank(n: int, rank: int, k: int) -> list[int]:
    """Return the k-subset at rank. Invalid sizes, ranks or overflow raise errors.

    Units: dimensionless.

    >>> combination_unrank(4, 1, 2)
    [0, 2]
    """
    out = (_S * _integer("k", k))()
    _call("combination_unrank", _integer("n", n), _wide(rank), out, k)
    return list(out)


def _gray(function: str, name: str, value: int) -> int:
    out = _U()
    _call(function, _integer(name, value, 64), c.byref(out))
    return out.value


def gray_encode(value: int) -> int:
    """Encode an unsigned 64-bit integer as binary Gray code. Bad values raise an error.

    Units: dimensionless.

    >>> gray_encode(3)
    2
    """
    return _gray("gray_encode", "value", value)


def gray_decode(code: int) -> int:
    """Decode a 64-bit binary Gray code. Bad codes raise an error.

    Units: dimensionless.

    >>> gray_decode(2)
    3
    """
    return _gray("gray_decode", "code", code)


def set_partition_rank(growth: Sequence[int]) -> int:
    """Rank a restricted growth string of at most 25 labels. Bad strings raise an error.

    Units: dimensionless.

    >>> set_partition_rank([0, 0, 1])
    1
    """
    return _rank("set_partition_rank", "growth", growth)


def set_partition_unrank(rank: int, n: int) -> list[int]:
    """Return the growth string of n labels at rank. Bad ranks or sizes raise errors.

    Units: dimensionless.

    >>> set_partition_unrank(1, 3)
    [0, 0, 1]
    """
    out = (_S * _integer("n", n))()
    _call("set_partition_unrank", _wide(rank), out, n)
    return list(out)


def least_rotation(items: Sequence[int]) -> int:
    """Return the zero-based start of the least rotation. Labels must fit u64.

    Units: dimensionless.

    >>> least_rotation([2, 0, 1])
    1
    """
    data, out = _words("items", items), _S()
    _call("least_rotation", data, len(data), c.byref(out))
    return out.value


def _count(function: str, n: int, k: int) -> int:
    out = _Wide()
    _call(function, _integer("n", n), _integer("k", k), c.byref(out))
    return (out.hi << 64) | out.lo


def necklace_count(n: int, k: int) -> int:
    """Count length-n necklaces over k symbols. Invalid sizes or overflow raise errors.

    Units: dimensionless.

    >>> necklace_count(3, 2)
    4
    """
    return _count("necklace_count", n, k)


def bracelet_count(n: int, k: int) -> int:
    """Count length-n bracelets over k symbols. Invalid sizes or overflow raise errors.

    Units: dimensionless.

    >>> bracelet_count(3, 2)
    4
    """
    return _count("bracelet_count", n, k)


def _next(function: str, name: str, items: Sequence[int], *prefix: int) -> list[int] | None:
    data = _array(name, items)
    flag = _I()
    _call(function, *prefix, data, len(data), c.byref(flag))
    return list(data) if flag.value else None


def next_permutation(items: Sequence[int]) -> list[int] | None:
    """Return the next lexicographic permutation, or None. Labels must fit u64.

    Units: dimensionless.

    >>> next_permutation([0, 1, 2])
    [0, 2, 1]
    """
    data, flag = _words("items", items), _I()
    _call("next_permutation", data, len(data), c.byref(flag))
    return list(data) if flag.value else None


def next_combination(n: int, items: Sequence[int]) -> list[int] | None:
    """Return the next subset, or None. Invalid increasing subsets raise an error.

    Units: dimensionless.

    >>> next_combination(4, [0, 1])
    [0, 2]
    """
    return _next("next_combination", "items", items, _integer("n", n))


def next_set_partition(growth: Sequence[int]) -> list[int] | None:
    """Return the next growth string, or None. Invalid growth strings raise an error.

    Units: dimensionless.

    >>> next_set_partition([0, 0, 0])
    [0, 0, 1]
    """
    return _next("next_set_partition", "growth", growth)


def next_necklace(k: int, items: Sequence[int]) -> list[int] | None:
    """Return the next necklace over k symbols, or None. Invalid words raise an error.

    Units: dimensionless.

    >>> next_necklace(2, [0, 0, 0])
    [0, 0, 1]
    """
    return _next("next_necklace", "items", items, _integer("k", k))


def next_integer_partition(parts: Sequence[int]) -> list[int] | None:
    """Return the next descending partition, or None. Invalid parts raise an error.

    The full input is active. The package supplies spare capacity.

    Units: dimensionless.

    >>> next_integer_partition([4])
    [3, 1]
    """
    data = _array("parts", parts)
    capacity = len(data) + 1
    buffer = (_S * capacity)(*data)
    new_len, flag = _S(), _I()
    _call("next_integer_partition", buffer, capacity, len(data), c.byref(new_len), c.byref(flag))
    return list(buffer)[: new_len.value] if flag.value else None


def prufer_encode(n: int, edges: Sequence[int]) -> list[int]:
    """Return the Pruefer code of a labelled tree. Edges are flat vertex pairs.

    Invalid trees or vertex labels raise an error. Labels start at zero.

    Units: dimensionless.

    >>> prufer_encode(3, [0, 1, 1, 2])
    [1]
    """
    n = _integer("n", n)
    data, work, out = _array("edges", edges), (_S * n)(), (_S * max(0, n - 2))()
    _call("prufer_encode", n, data, len(data), work, len(work), out, len(out))
    return list(out)


def prufer_decode(code: Sequence[int]) -> list[int]:
    """Return flat tree edges for a Pruefer code. Invalid vertex labels raise an error.

    The tree has len(code) + 2 vertices. Labels start at zero.

    Units: dimensionless.

    >>> prufer_decode([1])
    [0, 1, 1, 2]
    """
    data = _array("code", code)
    work, out = (_S * (len(data) + 2))(), (_S * (2 * (len(data) + 1)))()
    _call("prufer_decode", data, len(data), work, len(work), out, len(out))
    return list(out)


def permutations(items: Sequence[int]) -> Iterator[list[int]]:
    """Yield items and each later permutation. Input order selects the start.

    Units: dimensionless.

    >>> list(permutations([0, 1]))
    [[0, 1], [1, 0]]
    """
    current: list[int] | None = list(_words("items", items))
    while current is not None:
        following = next_permutation(current)
        yield current
        current = following


def combinations(n: int, items: Sequence[int]) -> Iterator[list[int]]:
    """Yield an increasing subset and all later subsets. Bad inputs raise an error.

    Units: dimensionless.

    >>> list(combinations(3, [0, 1]))
    [[0, 1], [0, 2], [1, 2]]
    """
    current: list[int] | None = list(items)
    while current is not None:
        following = next_combination(n, current)
        yield current
        current = following


def _walk(
    items: Sequence[int], advance: Callable[[Sequence[int]], list[int] | None],
) -> Iterator[list[int]]:
    current: list[int] | None = list(items)
    while current is not None:
        following = advance(current)
        yield current
        current = following


def set_partitions(growth: Sequence[int]) -> Iterator[list[int]]:
    """Yield a growth string and all later strings. Bad inputs raise an error.

    Units: dimensionless.

    >>> list(set_partitions([0, 0]))
    [[0, 0], [0, 1]]
    """
    return _walk(growth, next_set_partition)


def integer_partitions(parts: Sequence[int]) -> Iterator[list[int]]:
    """Yield a partition and all later descending partitions. Bad parts raise an error.

    Units: dimensionless.

    >>> list(integer_partitions([3]))
    [[3], [2, 1], [1, 1, 1]]
    """
    return _walk(parts, next_integer_partition)


def necklaces(k: int, items: Sequence[int]) -> Iterator[list[int]]:
    """Yield a necklace and each later necklace over k symbols. Bad inputs raise an error.

    Units: dimensionless.

    >>> list(necklaces(2, [0, 0]))
    [[0, 0], [0, 1], [1, 1]]
    """
    current: list[int] | None = list(items)
    while current is not None:
        following = next_necklace(k, current)
        yield current
        current = following
