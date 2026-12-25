"""Generate the MEX gateway table and the MATLAB wrappers from the C header.

Usage: gen_mex.py [--write | --check | --list | --list-skipped]
"""

import difflib
import re
import sys
from pathlib import Path
from typing import Any

Func = dict[str, Any]

ROOT = Path(__file__).resolve().parents[2]
HEADER = ROOT / "capi" / "include" / "ricemath_combinatorics.h"
OUT = ROOT / "matlab" / "generated"
PREFIX = "rm_combinatorics_"
SCALAR_IN = {"size_t", "uint64_t"}
OUT_KINDS = {
    "uint64_t": "RM_OUT_U64",
    "size_t": "RM_OUT_SIZE",
    "int32_t": "RM_OUT_I32",
    "rm_combinatorics_u128": "RM_OUT_U128",
}
OUT_FIELD = {
    "uint64_t": "u64",
    "size_t": "size",
    "int32_t": "i32",
    "rm_combinatorics_u128": "u128",
}
OUT_DOC = {
    "uint64_t": "a uint64 array, same shape as the broadcast inputs",
    "size_t": "a uint64 array, same shape as the broadcast inputs",
    "int32_t": "an int32 array, same shape as the broadcast inputs",
    "rm_combinatorics_u128": "a struct with the uint64 arrays lo and hi (value = hi * 2^64 + lo)",
}


# Slice, buffer and in-out functions. Each entry: MATLAB arguments (kind u64, u128 or vec),
# scalar result kind (or none), vector result ("new", "inout" or none), the element type of
# the vector result, buffer lengths (out, work) as C expressions, the C call and optional
# statements that run before and after the call.
U = "u"
VEC_SPECS: dict[str, dict[str, Any]] = {
    "permutation_rank": {"args": [("p", "vec")], "out": "u128", "call": "P, &o->u128"},
    "permutation_unrank": {
        "args": [("rank", "u128"), ("n", "u64")],
        "vec": "new",
        "out_len": "c->s[0]",
        "call": "c->r, c->out.z, c->out.len",
    },
    "next_permutation": {
        "args": [("items", "vec")],
        "out": "i32",
        "vec": "inout",
        "elem": U,
        "call": "c->out.u, c->out.len, &o->i32",
    },
    "inverse": {
        "args": [("p", "vec")],
        "vec": "new",
        "out_len": "c->in[0].len",
        "call": "P, c->out.z, c->out.len",
    },
    "compose": {
        "args": [("p", "vec"), ("q", "vec")],
        "vec": "new",
        "out_len": "c->in[0].len",
        "call": "P, c->in[1].z, c->in[1].len, c->out.z, c->out.len",
    },
    "inversions": {"args": [("p", "vec")], "out": "u64", "call": "P, &o->u64"},
    "is_even": {"args": [("p", "vec")], "out": "i32", "call": "P, &o->i32"},
    "cycle_type": {
        "args": [("p", "vec")],
        "vec": "new",
        "out_len": "c->in[0].len",
        "call": "P, c->out.z, c->out.len, count",
        "trim": True,
    },
    "order": {"args": [("p", "vec")], "out": "u128", "call": "P, &o->u128"},
    "combination_rank": {
        "args": [("n", "u64"), ("items", "vec")],
        "out": "u128",
        "call": "(size_t)c->s[0], P, &o->u128",
    },
    "combination_unrank": {
        "args": [("n", "u64"), ("rank", "u128"), ("k", "u64")],
        "vec": "new",
        "out_len": "c->s[1]",
        "call": "(size_t)c->s[0], c->r, c->out.z, c->out.len",
    },
    "next_combination": {
        "args": [("n", "u64"), ("items", "vec")],
        "out": "i32",
        "vec": "inout",
        "call": "(size_t)c->s[0], c->out.z, c->out.len, &o->i32",
    },
    "least_rotation": {
        "args": [("items", "vec")],
        "out": "size",
        "call": "c->in[0].u, c->in[0].len, &o->size",
    },
    "next_necklace": {
        "args": [("k", "u64"), ("items", "vec")],
        "out": "i32",
        "vec": "inout",
        "call": "(size_t)c->s[0], c->out.z, c->out.len, &o->i32",
    },
    "set_partition_rank": {
        "args": [("growth", "vec")],
        "out": "u128",
        "call": "P, &o->u128",
    },
    "set_partition_unrank": {
        "args": [("rank", "u128"), ("n", "u64")],
        "vec": "new",
        "out_len": "c->s[0]",
        "call": "c->r, c->out.z, c->out.len",
    },
    "next_set_partition": {
        "args": [("growth", "vec")],
        "out": "i32",
        "vec": "inout",
        "call": "c->out.z, c->out.len, &o->i32",
    },
    "next_integer_partition": {
        "args": [("parts", "vec")],
        "out": "i32",
        "vec": "inout",
        "out_len": "rm_sum_len(&c->in[0])",
        "call": "c->out.z, c->out.len, c->in[0].len, count, &o->i32",
        "trim": True,
    },
    "prufer_encode": {
        "args": [("n", "u64"), ("edges", "vec")],
        "vec": "new",
        "out_len": "rm_sat_sub(c->s[0], 2)",
        "work_len": "(size_t)c->s[0]",
        "call": "(size_t)c->s[0], P, c->work.z, c->work.len, c->out.z, c->out.len",
    },
    "prufer_decode": {
        "args": [("code", "vec")],
        "vec": "new",
        "out_len": "2 * c->in[0].len + 2",
        "work_len": "c->in[0].len + 2",
        "call": "P, c->work.z, c->work.len, c->out.z, c->out.len",
    },
}
SCALAR_TYPE = {
    "size": "size_t",
    "u64": "uint64_t",
    "i32": "int32_t",
    "u128": "rm_combinatorics_u128",
}


def copyright_line() -> str:
    """Return the copyright line of LICENSE-MIT."""
    for line in (ROOT / "LICENSE-MIT").read_text().splitlines():
        if line.startswith("Copyright"):
            return line
    msg = "no copyright line in LICENSE-MIT"
    raise SystemExit(msg)


def parse_header() -> list[Func]:
    """Parse the C header into function records."""
    text = HEADER.read_text()
    funcs = []
    pattern = re.compile(
        r"/\*((?:(?!\*/).)*?)\*/\s*int32_t\s+" + PREFIX + r"(\w+)\(([^)]*)\);",
        re.DOTALL,
    )
    for match in pattern.finditer(text):
        doc = " ".join(part.strip(" *") for part in match.group(1).split("\n")).strip()
        params = []
        for piece in match.group(3).split(","):
            ctype, name = " ".join(piece.split()).rsplit(" ", 1)
            if ctype.endswith("*"):
                ctype = ctype[:-1].strip() + "*"
            if name.startswith("*"):
                ctype, name = ctype + "*", name[1:]
            params.append((ctype, name))
        funcs.append({"name": match.group(2), "doc": doc, "params": params})
    return funcs


def classify(func: Func) -> tuple[list[tuple[str, str]], str] | None:
    """Return (inputs, out_type), or None when the function needs a slice, buffer or callback."""
    params = func["params"][:-1]  # the last one is the detail pointer
    if not params or not params[-1][0].endswith("*"):
        return None
    out_name = params[-1][1]
    out_type = params[-1][0].rstrip("*").strip()
    ins = params[:-1]
    if out_type not in OUT_KINDS or out_name != "out":
        return None
    if any(ctype not in SCALAR_IN for ctype, _ in ins):
        return None
    return ins, out_type


def split(funcs: list[Func]) -> tuple[list[Func], list[Func]]:
    """Split into bound and skipped functions."""
    bound, skipped = [], []
    for func in funcs:
        info = classify(func)
        if func["name"] in VEC_SPECS:
            func["spec"] = VEC_SPECS[func["name"]]
            bound.append(func)
        elif info is None:
            skipped.append(func)
        else:
            func["ins"], func["out_type"] = info
            bound.append(func)
    return bound, skipped


def cargo_version() -> str:
    """Return the crate version of Cargo.toml."""
    for line in (ROOT / "Cargo.toml").read_text().splitlines():
        found = re.match(r'version\s*=\s*"([^"]+)"', line)
        if found:
            return found.group(1)
    msg = "no version in Cargo.toml"
    raise SystemExit(msg)


def vec_thunks(vbound: list[Func]) -> list[str]:
    """Return the C text of the slice, buffer and in-out thunks and their table."""
    kinds = {"u64": "RM_ARG_U64", "u128": "RM_ARG_U128", "vec": "RM_ARG_VEC"}
    lines: list[str] = []
    for func in vbound:
        spec, name = func["spec"], func["name"]
        call = spec["call"].replace("P", "c->in[0].z, c->in[0].len")
        lines += [
            f"static int32_t rm_vthunk_{name}(const rm_call *c, rm_out *o, size_t *count,",
            "    rm_combinatorics_detail *detail)",
            "{",
        ]
        if "o->" not in call:
            lines.append("    (void)o;")
        if "count" not in call:
            lines.append("    (void)count;")
        lines.append(f"    const int32_t status = {PREFIX}{name}({call}, detail);")
        if "after" in spec:
            lines.append(
                f"    if (status == RM_COMBINATORICS_OK) {{ {spec['after']} }}"
            )
        lines += ["    return status;", "}", ""]
        if "out_len" in spec or "work_len" in spec:
            lines += [
                f"static size_t rm_vlens_{name}(const rm_call *c, size_t *work)",
                "{",
                f"    *work = {spec.get('work_len', '0')};",
                f"    return {spec.get('out_len', '0')};",
                "}",
                "",
            ]
    lines.append("static const rm_ventry rm_vtable[] = {")
    for func in vbound:
        spec, name = func["spec"], func["name"]
        arg_kinds = ", ".join(kinds[k] for _, k in spec["args"])
        out = OUT_KINDS[SCALAR_TYPE[spec["out"]]] if "out" in spec else "RM_OUT_NONE"
        vec = {"new": 1, "inout": 2}.get(spec.get("vec"), 0)
        trim = 1 if spec.get("trim") else 0
        elem = 1 if spec.get("elem") == U else 0
        lens = (
            f"rm_vlens_{name}" if ("out_len" in spec or "work_len" in spec) else "NULL"
        )
        lines.append(
            f'    {{"{name}", {len(spec["args"])}, {{{arg_kinds}}}, {out}, {vec}, {trim}, {elem}, '
            f"{lens}, rm_vthunk_{name}}},"
        )
    lines += ["};", ""]
    return lines


def table(allbound: list[Func]) -> str:
    """Return the text of the gateway table header."""
    bound = [f for f in allbound if "spec" not in f]
    vbound = [f for f in allbound if "spec" in f]
    lines = [
        "/* Generated by tools/matlab/gen_mex.py from the C header. Do not edit. */",
        "#ifndef RICEMATH_COMBINATORICS_MEX_TABLE_H",
        "#define RICEMATH_COMBINATORICS_MEX_TABLE_H",
        "",
        '#include "ricemath_combinatorics.h"',
        "",
        f'#define RM_MEX_VERSION "{cargo_version()}"',
        "",
        "enum rm_out_kind { RM_OUT_U64, RM_OUT_SIZE, RM_OUT_I32, RM_OUT_U128, RM_OUT_NONE };",
        "",
        "typedef union rm_out {",
        "    uint64_t u64;",
        "    size_t size;",
        "    int32_t i32;",
        "    rm_combinatorics_u128 u128;",
        "} rm_out;",
        "",
        "typedef int32_t (*rm_thunk)(const uint64_t *args, rm_out *out,",
        "    rm_combinatorics_detail *detail);",
        "",
        "enum rm_arg_kind { RM_ARG_U64, RM_ARG_U128, RM_ARG_VEC };",
        "",
        "/* A slice or buffer; z holds size_t elements and u holds uint64_t elements. */",
        "typedef struct rm_vec {",
        "    size_t *z;",
        "    uint64_t *u;",
        "    size_t len;",
        "} rm_vec;",
        "",
        "typedef struct rm_call {",
        "    uint64_t s[3];",
        "    rm_combinatorics_u128 r;",
        "    rm_vec in[2];",
        "    rm_vec out;",
        "    rm_vec work;",
        "    size_t count;",
        "    size_t outn;",
        "} rm_call;",
        "",
        (
            "typedef int32_t (*rm_vthunk)(const rm_call *c, rm_out *o, size_t *count,\n"
            "    rm_combinatorics_detail *detail);"
        ),
        "typedef size_t (*rm_vlens)(const rm_call *c, size_t *work);",
        "",
        "typedef struct rm_ventry {",
        "    const char *name;",
        "    size_t nargs;",
        "    enum rm_arg_kind args[3];",
        "    enum rm_out_kind kind;",
        "    int vec_out; /* 0 none, 1 new buffer, 2 slice changed in place */",
        "    int trim; /* the result has `count` elements */",
        "    int elem_u64; /* the vector result holds uint64_t (else size_t) */",
        "    rm_vlens lens;",
        "    rm_vthunk call;",
        "} rm_ventry;",
        "",
        "#define RM_MAX_BUFFER ((size_t)1 << 26)",
        "",
        "/* Subtract, and stop at zero. */",
        "static size_t rm_sat_sub(uint64_t value, size_t amount)",
        "{",
        "    return (value > amount) ? (size_t)(value - amount) : 0;",
        "}",
        "",
        "/* The buffer size of a partition: the sum of the parts, at least the length. */",
        "static size_t rm_sum_len(const rm_vec *v)",
        "{",
        "    size_t sum = 0;",
        "    for (size_t i = 0; i < v->len; i++) {",
        "        sum = (v->z[i] > RM_MAX_BUFFER - sum) ? RM_MAX_BUFFER : sum + v->z[i];",
        "    }",
        "    return (sum > v->len) ? sum : v->len;",
        "}",
        "",
        "typedef struct rm_entry {",
        "    const char *name;",
        "    size_t nargs;",
        "    enum rm_out_kind kind;",
        "    rm_thunk call;",
        "} rm_entry;",
        "",
    ]
    for func in bound:
        args = [
            f"(size_t)args[{i}]" if t == "size_t" else f"args[{i}]"
            for i, (t, _) in enumerate(func["ins"])
        ]
        args.extend((f"&out->{OUT_FIELD[func['out_type']]}", "detail"))
        lines += [
            f"static int32_t rm_thunk_{func['name']}(const uint64_t *args, rm_out *out,",
            "    rm_combinatorics_detail *detail)",
            "{",
            f"    return {PREFIX}{func['name']}({', '.join(args)});",
            "}",
            "",
        ]
    lines.append("static const rm_entry rm_table[] = {")
    for func in bound:
        name = func["name"]
        kind = OUT_KINDS[func["out_type"]]
        lines.append(f'    {{"{name}", {len(func["ins"])}, {kind}, rm_thunk_{name}}},')
    lines += ["};", ""]
    lines += vec_thunks(vbound)
    lines += ["#endif", ""]
    return "\n".join(lines)


def vec_wrapper(func: Func) -> str:
    """Return the text of one wrapper of a slice, buffer or in-place function."""
    name, spec = func["name"], func["spec"]
    ins = [n for n, _ in spec["args"]]
    arglist = ", ".join(ins)
    inout = spec.get("vec") == "inout"
    head = f"[{ins[-1]}, has_next]" if inout else "result"
    full = f"[{ins[-1]}, has_next, err]" if inout else "[result, err]"
    natural = 2 if inout else 1
    lines = [
        f"function {full} = {name}({arglist})",
        f"%{name.upper()} {func['doc']}",
        f"%   {head} = ricemath.combinatorics.{name}({arglist})",
        f"%   {full} = ricemath.combinatorics.{name}({arglist})",
        "%",
        "%   Inputs are real arrays of whole numbers. Values are converted to double.",
    ]
    for n, kind in spec["args"]:
        if kind == "vec":
            lines.append(
                f"%     {n}: a real vector of whole numbers (may be empty); no unit"
            )
        elif kind == "u128":
            lines.append(
                f"%     {n}: a whole number, or a struct with the uint64 fields lo and hi"
            )
        else:
            lines.append(
                f"%     {n}: whole number from 0 to 2^64 - 1 (a count or a value, no unit)"
            )
    if spec.get("vec") == "new":
        lines.append(
            "%   Output: RESULT is a uint64 column vector; the gateway sizes the buffer."
        )
    elif inout:
        lines.append(
            f"%   Output: {ins[-1]} is the next value (uint64 column vector); HAS_NEXT is an int32."
        )
    else:
        lines.append(f"%   Output: RESULT is {OUT_DOC[SCALAR_TYPE[spec['out']]]}.")
    lines += [
        "%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,",
        "%   where kind is invalid_input, length, overflow, null_pointer or internal.",
        "%   With one more output, ERR is [] on success, and on a C status the call does not",
        "%   throw: the result is [] and ERR has status, kind_name, message, name and reason.",
        "%",
        f"%   {copyright_line()}",
        "",
        f"    {full} = ricemath_combinatorics_call(nargout, {natural}, '{name}'"
        + "".join(f", {n}" for n in ins)
        + ");",
        "end",
        "",
    ]
    return "\n".join(lines)


def wrapper(func: Func) -> str:
    """Return the text of one wrapper file."""
    if "spec" in func:
        return vec_wrapper(func)
    name = func["name"]
    ins = [n for _, n in func["ins"]]
    arglist = ", ".join(ins)
    lines = [
        f"function [result, err] = {name}({arglist})",
        f"%{name.upper()} {func['doc']}",
        f"%   RESULT = ricemath.combinatorics.{name}({arglist})",
        f"%   [RESULT, ERR] = ricemath.combinatorics.{name}({arglist})",
        "%",
        "%   Inputs are real arrays of whole numbers. Scalars broadcast; all other",
        "%   inputs must have the same size. Values are converted to double.",
    ]
    lines.extend(
        f"%     {n}: whole number from 0 to 2^64 - 1 (a count or a value, no unit)"
        for n in ins
    )
    lines += [
        f"%   Output: RESULT is {OUT_DOC[func['out_type']]}.",
        "%   Errors: ricemath:combinatorics:<kind> with the detail text of the C library,",
        "%   where kind is invalid_input, length, overflow, null_pointer or internal.",
        "%   With two outputs, ERR is [] on success, and on a C status the call does not",
        "%   throw: RESULT is [] and ERR has status, kind_name, message, name and reason.",
        "%",
        f"%   {copyright_line()}",
        "",
        f"    [result, err] = ricemath_combinatorics_call(nargout, 1, '{name}'"
        + "".join(f", {n}" for n in ins)
        + ");",
        "end",
        "",
    ]
    return "\n".join(lines)


def version_wrapper() -> str:
    """Return the text of the version wrapper."""
    return "\n".join(
        [
            "function result = version()",
            "%VERSION The version of the library, from Cargo.toml.",
            "%   RESULT = ricemath.combinatorics.version() returns a character vector.",
            "%   Errors: none.",
            "%",
            f"%   {copyright_line()}",
            "",
            "    result = ricemath_combinatorics_call('version');",
            "end",
            "",
        ]
    )


def build() -> tuple[dict[Path, str], list[Func], list[Func]]:
    """Build every generated file in memory."""
    bound, skipped = split(parse_header())
    pkg = OUT / "+ricemath" / "+combinatorics"
    bound.sort(key=lambda f: "spec" in f)
    files = {
        OUT / "ricemath_combinatorics_mex_table.h": table(bound),
        OUT / "miss_hit.cfg": "enable: false\n",
        pkg / "version.m": version_wrapper(),
    }
    for func in bound:
        files[pkg / f"{func['name']}.m"] = wrapper(func)
    return files, bound, skipped


def check(files: dict[Path, str]) -> int:
    """Compare the files with the disk; print a diff; return 1 on a difference."""
    bad = False
    for path in sorted(files):
        current = path.read_text() if path.exists() else ""
        if current != files[path]:
            bad = True
            rel = path.relative_to(ROOT)
            sys.stdout.writelines(
                difflib.unified_diff(
                    current.splitlines(keepends=True),
                    files[path].splitlines(keepends=True),
                    f"a/{rel}",
                    f"b/{rel}",
                )
            )
    present = [p for p in OUT.rglob("*") if p.is_file()] if OUT.exists() else []
    for path in sorted(p for p in present if p not in files):
        bad = True
        print(f"stale file: {path.relative_to(ROOT)}")
    return 1 if bad else 0


def main(argv: list[str]) -> int:
    """Run the command of argv."""
    files, bound, skipped = build()
    mode = argv[1] if len(argv) > 1 else "--write"
    if mode == "--list":
        print("\n".join(f["name"] for f in bound))
    elif mode == "--list-skipped":
        print("\n".join(f["name"] for f in skipped))
    elif mode == "--check":
        return check(files)
    elif mode == "--write":
        for path, text in files.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
