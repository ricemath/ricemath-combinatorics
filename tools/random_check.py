"""Draw reproducible scalar C inputs, check number forms, and write a bit-exact table."""

from __future__ import annotations

import argparse
import ast
import contextlib
import csv
import ctypes
import io
import math
import os
import random
import re
import secrets
import struct
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PREFIX = "rm_combinatorics_"
NATIVE_RELATIVE_LIMIT = 1e-4
EXACT_RELATIVE_LIMIT = 1e-9
EXACT_ABSOLUTE_LIMIT = 1e-12
MAX_REDRAWS = 20
TYPES = {
    "double": ctypes.c_double, "float": ctypes.c_float,
    "int8_t": ctypes.c_int8, "uint8_t": ctypes.c_uint8,
    "int16_t": ctypes.c_int16, "uint16_t": ctypes.c_uint16,
    "int32_t": ctypes.c_int32, "uint32_t": ctypes.c_uint32,
    "int64_t": ctypes.c_int64, "uint64_t": ctypes.c_uint64,
    "size_t": ctypes.c_size_t, "int": ctypes.c_int, "unsigned int": ctypes.c_uint,
}


@dataclass
class Function:
    """A supported C function with a status and one scalar output pointer."""

    name: str
    inputs: list[tuple[str, str]]
    result: str
    detail: bool = True
    direct: bool = False


@dataclass
class Schema:
    """C types and the scalar function inventory."""

    types: dict[str, type]
    kinds: dict[str, str]
    functions: list[Function]
    excluded: dict[str, str]


def parse_header(text: str) -> Schema:
    """Read declarations; never guess the layout of an unsupported structure."""
    text = re.sub(r"/\*.*?\*/|//[^\n]*", "", text, flags=re.DOTALL)
    types, kinds = dict(TYPES), {}
    for tag, body, alias in re.findall(r"typedef\s+struct\s+(\w+)\s*{(.*?)}\s*(\w+);", text, re.DOTALL):
        fields = re.findall(r"(\w+)\s+(\w+)\s*;", body)
        names = [name for _, name in fields]
        kind = "ratio" if names in (["numerator", "denominator"], ["num", "den"]) else ""
        if names in (["value", "uncertainty"], ["value", "standard_uncertainty"]):
            kind = "uncertain"
        if kind and all(ctype in types for ctype, _ in fields):
            types[alias] = type(tag, (ctypes.Structure,), {
                "_fields_": [(name, types[ctype]) for ctype, name in fields],
            })
            kinds[alias] = kind
    functions, excluded = [], {}
    pattern = r"([\w\s*]+?)\s+(rm_\w+)\s*\(([^;{}]*)\)\s*;"
    for ret, symbol, params in re.findall(pattern, text):
        name = symbol.removeprefix(PREFIX)
        parsed = []
        for param in params.split(","):
            match = re.fullmatch(r"\s*(.*?)\s*\b(\w+)\s*", param)
            if match and param.strip() != "void":
                parsed.append((re.sub(r"\s+", " ", match[1]).replace(" *", "*"), match[2]))
        detail = bool(parsed and parsed[-1][1] == "detail" and parsed[-1][0].endswith("*"))
        args = parsed[:-1] if detail else parsed
        outputs = [(ctype[:-1], key) for ctype, key in args if ctype.endswith("*")]
        direct = not outputs and ret.strip() in types
        result = ret.strip() if direct else outputs[0][0] if len(outputs) == 1 else ""
        inputs = args if direct else args[:-1]
        if (result not in types or any(t not in types for t, _ in inputs)
                or (not direct and (len(outputs) != 1 or args[-1][1] != "out"))):
            excluded[name] = "array, text, batch, multiple outputs or unsupported structure"
        else:
            functions.append(Function(name, inputs, result, detail, direct))
    if not functions and not excluded:
        message = "no C prototypes found"
        raise ValueError(message)
    return Schema(types, kinds, functions, excluded)


def rows(path: Path) -> list[dict[str, str]]:
    """Read an optional tab-separated source list."""
    if not path.exists():
        return []
    lines = [line for line in path.read_text().splitlines() if line and not line.startswith("#")]
    return list(csv.DictReader(lines, delimiter="\t"))


def inventory(schema: Schema, root: Path) -> tuple[dict, dict, set[str]]:
    """Read ranges, examples, form methods and recorded findings."""
    folder = root / "tools/random_inputs.d"
    excluded = {row["function"]: row["reason"] for row in rows(folder / "not-drawn.tsv")}
    if excluded != schema.excluded:
        message = "not-drawn.tsv differs from the C header inventory"
        raise ValueError(message)
    ranges = {}
    for row in rows(folder / "ranges.tsv"):
        ranges.setdefault(row["function"], {})[row["input"]] = row
    forms = {}
    lists = [root / "docs/number-forms.tsv"]
    if not lists[0].exists():
        lists = sorted((root / "docs/number-forms").glob("*.tsv"))
    for path in lists:
        for row in rows(path):
            forms[row["function"]] = row
    findings = {row["function"] for row in rows(folder / "findings.tsv")}
    return ranges, forms, findings


def examples(name: str, forms: dict, root: Path) -> list | None:
    """Use the number-form example, then a scalar YAML example when present."""
    value = forms.get(name, {}).get("example", "")
    if not value:
        for folder in (root / "spec/functions", root / "spec"):
            path = folder / f"{name}.yaml"
            if path.exists():
                match = re.search(r"(?m)^example:\s*(.+)$", path.read_text())
                if match:
                    value = match[1]
                    break
    if not value:
        return None
    parsed = ast.literal_eval(value)
    return list(parsed) if isinstance(parsed, (tuple, list)) else [parsed]


def draw(func: Function, rng: random.Random, ranges: dict, forms: dict, root: Path) -> list | None:
    """Draw in parameter order; range lines override individual example inputs."""
    base = re.sub(r"_(f32|u|ratio|i64)$", "", func.name)
    example = examples(base, forms, root)
    chosen = []
    for index, (ctype, key) in enumerate(func.inputs):
        rule = ranges.get(base, {}).get(key)
        if rule:
            low, high = float(rule["low"]), float(rule["high"])
            if rule["kind"] == "integer":
                value = rng.randint(int(rule["low"]), int(rule["high"]))
            elif rule["kind"] == "log":
                value = math.exp(rng.uniform(math.log(low), math.log(high)))
            elif rule["kind"] == "real":
                value = rng.uniform(low, high)
            else:
                message = f"unknown range kind: {rule['kind']}"
                raise ValueError(message)
        elif example is not None and index < len(example):
            value = example[index]
            if ctype in {"double", "float"}:
                value *= math.exp(rng.uniform(math.log(1 / 4), math.log(4)))
        else:
            return None
        chosen.append(value)
    return chosen


def cell(value: object, ctype: str, schema: Schema) -> str:
    """Encode a value without losing a bit."""
    if ctype in schema.kinds:
        fields = [getattr(value, name) for name, _ in schema.types[ctype]._fields_]
        if schema.kinds[ctype] == "ratio":
            return f"r:{fields[0]}/{fields[1]}"
        return "u:" + ",".join(cell(item, "double", schema) for item in fields)
    if ctype in {"double", "float"}:
        code, prefix = ("d", "d:") if ctype == "double" else ("f", "f:")
        return prefix + struct.pack(">" + code, value).hex()
    return f"i:{value}"


def numeric(value: object, ctype: str, schema: Schema) -> float:
    """Convert a scalar or number form to a comparison value."""
    if ctype in schema.kinds:
        fields = [getattr(value, name) for name, _ in schema.types[ctype]._fields_]
        return fields[0] / fields[1] if schema.kinds[ctype] == "ratio" else fields[0]
    return float(value)


def invoke(library: object, func: Function, values: list, schema: Schema) -> tuple[int, object]:
    """Call the declared ABI and keep an error status for redraws."""
    call = getattr(library, PREFIX + func.name)
    call.argtypes = [schema.types[t] for t, _ in func.inputs]
    args = [schema.types[t](v) if t not in schema.kinds else v
            for (t, _), v in zip(func.inputs, values, strict=True)]
    if func.direct:
        call.restype = schema.types[func.result]
        return 0, call(*args)
    result = schema.types[func.result]()
    call.argtypes += [ctypes.POINTER(schema.types[func.result])]
    args.append(ctypes.byref(result))
    if func.detail:
        call.argtypes.append(ctypes.c_void_p)
        args.append(None)
    call.restype = ctypes.c_int32
    status = call(*args)
    return status, result if func.result in schema.kinds else result.value


def form_inputs(func: Function, plain: Function, values: list, rng: random.Random,
                schema: Schema) -> tuple[list, list]:
    """Build form inputs and the matching plain inputs for a fair comparison."""
    converted, reference = [], []
    for (ctype, _), (pt, _), value in zip(func.inputs, plain.inputs, values, strict=True):
        if ctype in schema.kinds:
            kind = schema.kinds[ctype]
            if kind == "ratio":
                num, den = rng.randint(-1000 if value < 0 else 0, 1000), rng.randint(1, 1000)
                item = schema.types[ctype](num, den)
            else:
                item = schema.types[ctype](value, abs(value) * 10 ** rng.uniform(-6, -2))
            reference.append(numeric(item, ctype, schema))
        else:
            item = schema.types[ctype](rng.randint(0, 1000) if func.name.endswith("_i64")
                                       and pt in {"double", "float"} else value).value
            reference.append(item)
        converted.append(item)
    return converted, reference


def compare(func: Function, actual: object, expected: object, schema: Schema,
            forms: dict) -> tuple[bool, float, float]:
    """Apply the named limits; rounded forms must match the reference bits."""
    base, suffix = func.name.rsplit("_", 1)
    value = numeric(actual, func.result, schema)
    expected = float(expected)
    difference = abs(value - expected)
    column = {"f32": "f32", "u": "uncertain", "ratio": "ratio", "i64": "integer"}[suffix]
    method = forms.get(base, {}).get(column, "rounded")
    if suffix == "u":
        fields = [getattr(actual, name) for name, _ in schema.types[func.result]._fields_]
        valid = math.isfinite(fields[1]) and fields[1] >= 0
        return valid and struct.pack(">d", value) == struct.pack(">d", expected), difference, 0.0
    if method == "native":
        limit = abs(expected) * NATIVE_RELATIVE_LIMIT
    elif method == "exact":
        limit = max(abs(expected) * EXACT_RELATIVE_LIMIT, EXACT_ABSOLUTE_LIMIT)
    else:
        ctype = "float" if suffix == "f32" else "double"
        rounded = schema.types[ctype](expected).value
        return cell(value, ctype, schema) == cell(rounded, ctype, schema), abs(value - rounded), 0.0
    return math.isfinite(value) and difference <= limit, difference, limit


@dataclass
class Check:
    """One run and its comparison context."""

    library: object
    schema: Schema
    root: Path
    seed: int
    count: int
    table: io.StringIO
    ranges: dict
    forms: dict
    failures: int = 0
    cases: int = 0


def failure(check: Check, func: Function, values: list, actual: object,
            comparison: tuple) -> None:
    """Print decimal values and exact input/result bits for a repeatable finding."""
    expected, difference, limit = comparison
    schema = check.schema
    inputs = ",".join(f"{numeric(v, t, schema):.17g}({cell(v, t, schema)})"
                      for (t, _), v in zip(func.inputs, values, strict=True))
    print(f"seed {check.seed} {func.name} inputs={inputs} actual="
          f"{numeric(actual, func.result, schema):.17g} ({cell(actual, func.result, schema)}) "
          f"expected={expected!s} difference={difference:.17g} limit={limit:.17g}")


def case(check: Check, func: Function, rng: random.Random, functions: dict) -> int:
    """Return 1 for a case, 0 for exhausted retries, or -1 for missing inputs."""
    for _attempt in range(MAX_REDRAWS + 1):
        values = draw(func, rng, check.ranges, check.forms, check.root)
        if values is None:
            return -1
        base = re.sub(r"_(f32|u|ratio|i64)$", "", func.name)
        plain = functions.get(base) if base != func.name else None
        if base != func.name and plain is None:
            message = f"{func.name}: plain function is missing"
            raise ValueError(message)
        if plain:
            values, reference = form_inputs(func, plain, values, rng, check.schema)
            status, expected = invoke(check.library, plain, reference, check.schema)
            if status:
                continue
        status, actual = invoke(check.library, func, values, check.schema)
        if status:
            continue
        check.cases += 1
        check.table.write("\t".join([func.name, *(cell(v, t, check.schema) for (t, _), v
                          in zip(func.inputs, values, strict=True)),
                          cell(actual, func.result, check.schema)]) + "\n")
        if plain:
            ok, difference, limit = compare(func, actual, expected, check.schema, check.forms)
            if not ok:
                check.failures += 1
                failure(check, func, values, actual, (expected, difference, limit))
        return 1
    check.failures += 1
    print(f"seed {check.seed} {func.name}: no valid case after {MAX_REDRAWS} redraws")
    return 0


def run(check: Check) -> int:
    """Draw all eligible cases and compare each form with its plain function."""
    print(f"random check: seed {check.seed}")
    check.table.write(f"# seed {check.seed}\n")
    rng = random.Random(check.seed)  # noqa: S311 -- Repeatable inputs, not security tokens.
    check.ranges, check.forms, findings = inventory(check.schema, check.root)
    print(f"open findings: {len(findings)}")
    functions = {func.name: func for func in check.schema.functions}
    drawn, missing = 0, []
    for func in check.schema.functions:
        if func.name in findings:
            continue
        valid_cases = 0
        for _ in range(check.count):
            outcome = case(check, func, rng, functions)
            if outcome == -1:
                missing.append(func.name)
                break
            valid_cases += outcome
        drawn += bool(valid_cases)
    print(f"no inputs: {len(missing)}" + (" " + ", ".join(missing) if missing else ""))
    if not check.cases:
        check.failures += 1
        print("random check: table has no case")
    if check.failures:
        print(f"random check: {check.failures} failures; "
              f"repeat with RICEMATH_RANDOM_SEED={check.seed}")
        return 1
    print(f"random check: {check.cases} cases, {drawn} functions, 0 failures")
    return 0


def library_path(root: Path) -> Path:
    """Use the explicit library or the gate's release library, with no silent fallback."""
    override = os.environ.get("RICEMATH_COMBINATORICS_LIB")
    if override:
        return Path(override).resolve()
    name = ("ricemath_combinatorics_capi.dll" if sys.platform == "win32" else
            "libricemath_combinatorics_capi.dylib" if sys.platform == "darwin" else
            "libricemath_combinatorics_capi.so")
    return root / "target/release" / name


def positive_count(count: int) -> None:
    """Reject a run with no requested cases."""
    if count < 1:
        message = "count must be positive"
        raise ValueError(message)


def main(argv: list[str] | None = None) -> int:
    """Run the command; infrastructure errors fail with a repeat seed too."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--count", type=int, default=200)
    parser.add_argument("--table", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args(argv)
    if args.self_test:
        return self_test()
    seed = (int(os.environ["RICEMATH_RANDOM_SEED"]) if "RICEMATH_RANDOM_SEED" in os.environ
            else secrets.randbits(63))
    try:
        positive_count(args.count)
        schema = parse_header((ROOT / "capi/include/ricemath_combinatorics.h").read_text())
        library = ctypes.CDLL(str(library_path(ROOT)))
        table = io.StringIO()
        result = run(Check(library, schema, ROOT, seed, args.count, table, {}, {}))
        if args.table:
            args.table.write_text(table.getvalue())
    except (OSError, ValueError, AttributeError, OverflowError) as error:
        print(f"random check: seed {seed}")
        print(f"random check: {error}")
        print(f"random check: 1 failures; repeat with RICEMATH_RANDOM_SEED={seed}")
        return 1
    return result


def self_test() -> int:
    """Prove replay, fresh entropy, bounded redraws, diagnostics and scalar form rules."""
    print("random check: self-test pending")
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
