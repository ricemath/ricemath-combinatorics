"""Draw reproducible scalar C inputs, check number forms, and write a bit-exact table."""

from __future__ import annotations

import argparse
import ast
import contextlib
import csv
import ctypes
import importlib.util
import io
import math
import os
import random
import re
import secrets
import struct
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path
from types import ModuleType, SimpleNamespace
from typing import Any
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
PREFIX = "rm_combinatorics_"
NATIVE_RELATIVE_LIMIT = 1e-4
EXACT_RELATIVE_LIMIT = 1e-9
EXACT_ABSOLUTE_LIMIT = 1e-12
MPMATH_VERSION = "1.3.0"
REFERENCE_DIGITS = 50
MAX_REDRAWS = 20
TYPES = {
    "double": ctypes.c_double, "float": ctypes.c_float,
    "int8_t": ctypes.c_int8, "uint8_t": ctypes.c_uint8,
    "int16_t": ctypes.c_int16, "uint16_t": ctypes.c_uint16,
    "int32_t": ctypes.c_int32, "uint32_t": ctypes.c_uint32,
    "int64_t": ctypes.c_int64, "uint64_t": ctypes.c_uint64,
    "size_t": ctypes.c_size_t, "ptrdiff_t": ctypes.c_ssize_t,
    "intptr_t": ctypes.c_ssize_t, "uintptr_t": ctypes.c_size_t,
    "signed char": ctypes.c_int8, "unsigned char": ctypes.c_uint8,
    "short": ctypes.c_short, "unsigned short": ctypes.c_ushort,
    "int": ctypes.c_int, "unsigned": ctypes.c_uint, "unsigned int": ctypes.c_uint,
    "long": ctypes.c_long, "unsigned long": ctypes.c_ulong,
    "long long": ctypes.c_longlong, "unsigned long long": ctypes.c_ulonglong,
    "bool": ctypes.c_bool, "_Bool": ctypes.c_bool,
}


class InputRandom(random.Random):
    """A seeded source for repeatable test inputs only."""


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
    types, kinds = TYPES.copy(), {}
    structs = re.findall(r"typedef\s+struct\s+(\w+)\s*{(.*?)}\s*(\w+);", text, re.DOTALL)
    for tag, body, alias in structs:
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
        supported_params = True
        for param in params.split(","):
            match = re.fullmatch(r"\s*(.*?)\s*\b(\w+)\s*", param)
            if param.strip() == "void":
                continue
            if match:
                parsed.append((re.sub(r"\s+", " ", match[1]).replace(" *", "*").strip(), match[2]))
            else:
                supported_params = False
        detail = bool(parsed and parsed[-1][1] == "detail" and parsed[-1][0].endswith("*"))
        args = parsed[:-1] if detail else parsed
        outputs = [(ctype[:-1], key) for ctype, key in args if ctype.endswith("*")]
        direct = not outputs and ret.strip() in types
        result = ret.strip() if direct else outputs[0][0] if len(outputs) == 1 else ""
        inputs = args if direct else args[:-1]
        if (not supported_params or result not in types or any(t not in types for t, _ in inputs)
                or (not direct and (len(outputs) != 1 or args[-1][1] != "out"))):
            unsupported = [ctype for ctype, _ in inputs if ctype not in types]
            excluded[name] = (
                "non-scalar input: " + ", ".join(unsupported) if unsupported else
                f"unsupported result structure or type: {result}" if result not in types else
                "array, text, batch or multiple outputs")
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
    assert isinstance(value, (int, float))
    return f"i:{int(value)}"


def numeric(value: object, ctype: str, schema: Schema) -> float:
    """Convert a scalar or number form to a comparison value."""
    if ctype in schema.kinds:
        fields = [getattr(value, name) for name, _ in schema.types[ctype]._fields_]
        return fields[0] / fields[1] if schema.kinds[ctype] == "ratio" else fields[0]
    assert isinstance(value, (int, float))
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
                numerator_type = schema.types[ctype]._fields_[0][1]
                low = -1000 if value < 0 and numerator_type(-1).value < 0 else 0
                num, den = rng.randint(low, 1000), rng.randint(1, 1000)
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
    expected = numeric(expected, "double", schema)
    difference = abs(value - expected)
    column = {"f32": "f32", "u": "uncertain", "ratio": "ratio", "i64": "integer"}[suffix]
    method = forms.get(base, {}).get(column, "rounded")
    if suffix == "i64" and forms.get(base, {}).get("ratio") == "exact":
        method = "exact"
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
        expected = None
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
    rng = InputRandom(check.seed)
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


def load_mpmath() -> ModuleType | None:
    """Return mpmath, or print the missing tool line and return None."""
    try:
        mpmath = importlib.import_module("mpmath")
    except ImportError:
        mpmath = None
    if mpmath is None or mpmath.__version__ != MPMATH_VERSION:
        print(f"MISSING TOOL: mpmath (version {MPMATH_VERSION})")
        return None
    return mpmath


def reference_lines(root: Path) -> dict[str, dict[str, str]]:
    """Read every PROGRAM.tsv of tools/random_reference.d/ keyed by function."""
    lines: dict[str, dict[str, str]] = {}
    for path in sorted((root / "tools/random_reference.d").glob("*.tsv")):
        for row in rows(path):
            lines[row["function"]] = row
    return lines


def load_program(root: Path, name: str) -> ModuleType:
    """Import a program of tools/oracle/ as a module; it must write no file."""
    path = root / name
    spec = importlib.util.spec_from_file_location("reference_" + path.stem, path)
    if spec is None or spec.loader is None:
        message = f"cannot import {name}"
        raise ValueError(message)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def reference_case(check: Check, func: Function, line: dict[str, str], rng: random.Random,
                   tools: SimpleNamespace) -> int:
    """Compare one new draw with the reference; return 1 for a case, 0 for none, -1 no input."""
    module, mpmath = tools.module, tools.mpmath
    for _attempt in range(MAX_REDRAWS + 1):
        values = draw(func, rng, check.ranges, check.forms, check.root)
        if values is None:
            return -1
        status, actual = invoke(check.library, func, values, check.schema)
        if status:
            continue
        by_name = {key: value for (_, key), value in zip(func.inputs, values, strict=True)}
        names = [name for name in line["arguments"].split(",") if name]
        with mpmath.workdps(REFERENCE_DIGITS):
            expected = mpmath.mpf(getattr(module, line["callable"])(*(by_name[n] for n in names)))
            limit = max(abs(expected) * mpmath.mpf(line["relative"]), mpmath.mpf(line["absolute"]))
            shown = actual if isinstance(actual, int) else numeric(actual, func.result, check.schema)
            difference = abs(mpmath.mpf(shown) - expected)
        check.cases += 1
        if not difference <= limit:
            check.failures += 1
            inputs = ",".join(f"{key}={by_name[key]!r}" for _, key in func.inputs)
            print(f"seed {check.seed} {func.name} inputs={inputs} actual={actual!r} "
                  f"reference={mpmath.nstr(expected, 30)} "
                  f"difference={mpmath.nstr(difference, 10)} limit={mpmath.nstr(limit, 10)}")
        return 1
    check.failures += 1
    print(f"seed {check.seed} {func.name}: no valid case after {MAX_REDRAWS} redraws")
    return 0


def run_reference(check: Check, *, complete: bool) -> int:
    """Draw new inputs and compare each function that has a reference line."""
    mpmath = load_mpmath()
    if mpmath is None:
        return 1
    print(f"random check: seed {check.seed}")
    rng = InputRandom(check.seed)
    check.ranges, check.forms, findings = inventory(check.schema, check.root)
    lines = reference_lines(check.root)
    compared, none, missing = 0, 0, []
    modules: dict[str, Any] = {}
    for func in check.schema.functions:
        line = lines.get(func.name)
        if func.name in findings:
            continue
        if line is None:
            missing.append(func.name)
        elif line["program"] == "none":
            none += 1
        else:
            module = modules.get(line["program"]) or load_program(check.root, line["program"])
            modules[line["program"]] = module
            tools = SimpleNamespace(module=module, mpmath=mpmath)
            outcomes = [reference_case(check, func, line, rng, tools)
                        for _ in range(check.count)]
            compared += any(outcome > 0 for outcome in outcomes)
            if -1 in outcomes:
                check.failures += 1
                print(f"{func.name}: no inputs to draw")
    print(f"reference: {compared} functions, none: {none}, no line: {len(missing)}, "
          f"open findings: {len(findings)}")
    if complete and missing:
        check.failures += 1
        print("random check: no line in tools/random_reference.d/ for " + ", ".join(missing))
    if check.failures:
        print(f"random check: {check.failures} failures; "
              f"repeat with RICEMATH_RANDOM_SEED={check.seed}")
        return 1
    print(f"random check: {check.cases} reference cases, 0 failures")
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
    parser.add_argument("--reference", action="store_true")
    parser.add_argument("--complete", action="store_true")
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
        check = Check(library, schema, ROOT, seed, args.count, table, {}, {})
        result = run_reference(check, complete=args.complete) if args.reference else run(check)
        if args.table:
            args.table.write_text(table.getvalue())
    except (OSError, ValueError, AttributeError, OverflowError) as error:
        print(f"random check: seed {seed}")
        print(f"random check: {error}")
        print(f"random check: 1 failures; repeat with RICEMATH_RANDOM_SEED={seed}")
        return 1
    return result


class StandInCall:
    """A small C ABI stand-in with controlled errors and wrong results."""

    def __init__(self, func: Function, schema: Schema) -> None:
        """Set the declared result type and fault controls."""
        self.func = func
        self.schema = schema
        self.reject = 0
        self.calls = 0
        self.wrong = 0

    def __call__(self, *args: object) -> int:
        """Write the first input through the declared C output pointer."""
        self.calls += 1
        if self.calls <= self.reject:
            return 1
        ctype = self.func.inputs[0][0]
        argument: Any = args[0]
        first = argument if ctype in self.schema.kinds else argument.value
        value = numeric(first, ctype, self.schema) + self.wrong
        result_type = self.schema.types[self.func.result]
        output: Any = args[len(self.func.inputs)]
        target = ctypes.cast(output, ctypes.POINTER(result_type)).contents
        if self.schema.kinds.get(self.func.result) == "ratio":
            target.numerator, target.denominator = first.numerator, first.denominator
        else:
            target.value = value
        return 0


def stand_in(root: Path) -> tuple[Schema, SimpleNamespace]:
    """Build a tiny scalar C API and its permitted input sources."""
    header = """
    typedef struct ratio { int64_t numerator; int64_t denominator; } ratio;
    typedef struct uncertain { double value; double standard_uncertainty; } uncertain;
    int32_t rm_combinatorics_sample(double x, double* out, void* detail);
    int32_t rm_combinatorics_sample_f32(float x, float* out, void* detail);
    int32_t rm_combinatorics_sample_u(uncertain x, uncertain* out, void* detail);
    int32_t rm_combinatorics_sample_ratio(ratio x, double* out, void* detail);
    int32_t rm_combinatorics_sample_i64(int64_t x, double* out, void* detail);
    int32_t rm_combinatorics_vector(const double* x, size_t n, double* out, void* detail);
    """
    path = root / "capi/include/ricemath_combinatorics.h"
    path.parent.mkdir(parents=True)
    path.write_text(header)
    schema = parse_header(header)
    folder = root / "tools/random_inputs.d"
    folder.mkdir(parents=True)
    (folder / "ranges.tsv").write_text(
        "function\tinput\tlow\thigh\tkind\n"
        "sample\tx\t1\t4\treal\n")
    (folder / "not-drawn.tsv").write_text(
        "function\treason\n" + "".join(f"{n}\t{r}\n" for n, r in schema.excluded.items()))
    library = SimpleNamespace(**{PREFIX + f.name: StandInCall(f, schema) for f in schema.functions})
    return schema, library


def captured_main(args: list[str]) -> tuple[int, str]:
    """Capture command output without changing the command's error handling."""
    output = io.StringIO()
    with contextlib.redirect_stdout(output):
        status = main(args)
    return status, output.getvalue()


def seed_tests(root: Path) -> None:
    """Check new seeds, byte-for-byte replay, cells and error diagnostics."""
    table = root / "cases.tsv"
    args = ["--count", "3", "--table", str(table)]
    with patch.dict(os.environ, {"RICEMATH_RANDOM_SEED": "123"}):
        first = captured_main(args)
        data = table.read_bytes()
        assert first[0] == 0, first
        assert first[1].startswith("random check: seed 123\n")
        assert captured_main(args) == first
        assert table.read_bytes() == data
        assert len(data.splitlines()) == 16
        assert b"f:" in data
        assert b"u:d:" in data
        assert b"r:" in data
        assert b"i:" in data
    with patch.dict(os.environ):
        os.environ.pop("RICEMATH_RANDOM_SEED", None)
        fresh = captured_main(args)
        data = table.read_bytes()
        second = captured_main(args)
        assert fresh[0] == second[0] == 0
        assert fresh[1].splitlines()[0] != second[1].splitlines()[0]
        assert data.splitlines()[1:] != table.read_bytes().splitlines()[1:]


def fault_tests(root: Path, schema: Schema, library: SimpleNamespace) -> None:
    """Wrong results fail; Rust errors retry only up to the fixed bound."""
    call = library.rm_combinatorics_sample_f32
    call.wrong = 1
    with patch.dict(os.environ, {"RICEMATH_RANDOM_SEED": "123"}):
        status, text = captured_main(["--count", "1"])
        assert status == 1
        assert "repeat with RICEMATH_RANDOM_SEED=123" in text
        for field in ("sample_f32", "inputs=", "actual=", "expected=",
                      "difference=", "limit=", "f:"):
            assert field in text, text
    call.wrong = 0
    call = library.rm_combinatorics_sample
    call.calls, call.reject = 0, 1
    with contextlib.redirect_stdout(io.StringIO()):
        check = Check(library, schema, root, 9, 1, io.StringIO(), {}, {})
        assert run(check) == 0
    call.calls, call.reject = 0, 100000
    single = Schema(schema.types, schema.kinds, [schema.functions[0]], schema.excluded)
    with contextlib.redirect_stdout(io.StringIO()):
        assert run(Check(library, single, root, 9, 1, io.StringIO(), {}, {})) == 1
    assert call.calls == MAX_REDRAWS + 1
    call.reject = 0
    with patch.object(ctypes, "CDLL", side_effect=OSError("missing C library")):
        status, text = captured_main(["--count", "1"])
        assert status == 1
        assert "missing C library" in text
    folder = root / "tools/random_inputs.d"
    original = (folder / "not-drawn.tsv").read_text()
    (folder / "not-drawn.tsv").write_text("function\treason\n")
    status, text = captured_main(["--count", "1"])
    assert status == 1
    assert "not-drawn.tsv differs" in text
    (folder / "not-drawn.tsv").write_text(original)
    (folder / "findings.tsv").write_text("function\tseed\tinputs\tactual\texpected\n"
                                         "sample_f32\t123\tx\t2\t1\n")
    library.rm_combinatorics_sample_f32.wrong = 1
    status, text = captured_main(["--count", "1"])
    assert status == 0
    assert "open findings: 1" in text
    library.rm_combinatorics_sample_f32.wrong = 0
    (folder / "findings.tsv").write_text("function\tseed\tinputs\tactual\texpected\n")
    (root / "tools/random_inputs.d/ranges.tsv").write_text("function\tinput\tlow\thigh\tkind\n")
    status, text = captured_main(["--count", "1"])
    assert status == 1
    assert "table has no case" in text
    assert "no inputs: 5" in text


def reference_tests(root: Path) -> None:
    """Check that a wrong reference exits 1 and a missing line fails when complete."""
    folder = root / "tools/random_reference.d"
    folder.mkdir()
    (root / "tools/oracle").mkdir()
    (root / "tools/oracle/sample.py").write_text(
        "import mpmath\n\ndef right(x):\n"
        "    assert mpmath.mp.dps == 50\n    return x\n\n"
        "def wrong(x):\n    return x + 1\n")
    head = "function\tprogram\tcallable\targuments\trelative\tabsolute\tsource\n"

    def line(name: str) -> None:
        """Write one reference line for the sample function."""
        row_text = f"sample\ttools/oracle/sample.py\t{name}\tx\t1e-9\t0\tdefinition\n"
        (folder / "sample.tsv").write_text(head + row_text)

    (root / "tools/random_inputs.d/ranges.tsv").write_text(
        "function\tinput\tlow\thigh\tkind\nsample\tx\t1\t4\treal\n")
    with patch.dict(os.environ, {"RICEMATH_RANDOM_SEED": "77"}):
        line("right")
        mpmath = importlib.import_module("mpmath")
        precision = mpmath.mp.dps
        status, text = captured_main(["--reference", "--count", "2"])
        assert status == 0, text
        assert mpmath.mp.dps == precision
        assert "reference: 1 functions, none: 0, no line: 4, open findings: 0" in text
        assert captured_main(["--reference", "--count", "2"]) == (status, text)
        status, text = captured_main(["--reference", "--complete", "--count", "2"])
        assert status == 1
        assert "no line in tools/random_reference.d/" in text
        line("wrong")
        status, text = captured_main(["--reference", "--count", "2"])
        assert status == 1
        for field in ("seed 77", "sample", "inputs=x=", "actual=", "reference=",
                      "difference=", "limit=", "repeat with RICEMATH_RANDOM_SEED=77"):
            assert field in text, text
        (folder / "sample.tsv").write_text(head + "sample\tnone\t\t\t\t\tno closed form\n")
        status, text = captured_main(["--reference", "--count", "2"])
        assert status == 0
        assert "reference: 0 functions, none: 1, no line: 4" in text
        with patch.dict("sys.modules", {"mpmath": None}):
            status, text = captured_main(["--reference"])
        assert status == 1
        assert "MISSING TOOL: mpmath (version 1.3.0)" in text


def comparison_tests(schema: Schema) -> None:
    """Check exact, native, signed zero and uncertainty edge cases."""
    plain, single, uncertain, ratio, _ = schema.functions
    assert plain.result == "double"
    assert compare(single, -0.0, 0.0, schema, {})[0] is False
    assert compare(single, 1.00001, 1.0, schema, {"sample": {"f32": "native"}})[0]
    assert not compare(single, 1.01, 1.0, schema, {"sample": {"f32": "native"}})[0]
    assert compare(ratio, 1e-13, 0.0, schema, {"sample": {"ratio": "exact"}})[0]
    assert not compare(ratio, 1e-8, 0.0, schema, {"sample": {"ratio": "exact"}})[0]
    measured = schema.types[uncertain.result]
    for uncertainty in (-1.0, math.nan, math.inf):
        assert not compare(uncertain, measured(1, uncertainty), 1, schema, {})[0]
    assert compare(uncertain, measured(1, 0), 1, schema, {})[0]
    exact_ratio = Function("sample_ratio", ratio.inputs, "ratio")
    exact_value = schema.types["ratio"](1, 3)
    assert compare(exact_ratio, exact_value, 1 / 3, schema,
                   {"sample": {"ratio": "exact"}})[0]
    array_header = "int32_t rm_combinatorics_array(double x[4]);"
    assert set(parse_header(array_header).excluded) == {"array"}
    assert cell(1.0, "double", schema) == "d:3ff0000000000000"
    assert cell(1.0, "float", schema) == "f:3f800000"


def self_test() -> int:
    """Prove replay, fresh entropy, bounded redraws, diagnostics and scalar form rules."""
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        schema, library = stand_in(root)
        assert len(schema.functions) == 5
        assert set(schema.excluded) == {"vector"}
        with patch.dict(globals(), ROOT=root), patch.object(ctypes, "CDLL", return_value=library):
            seed_tests(root)
            comparison_tests(schema)
            fault_tests(root, schema, library)
            reference_tests(root)
    print("random check: self-test passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
