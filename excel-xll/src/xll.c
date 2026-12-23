/* The XLL: registration, error mapping and the UDFs over the static library of capi/. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

#include "ricemath_combinatorics.h"
#include "xll_abi.h"

#define XLL_EXPORT __declspec(dllexport)
#define MAX_CELLS 16384U
#define MAX_TEXT 256U
#define MAX_ARGS 12U
#define TYPE_MASK 0x0FFFU
#define EXACT_LIMIT 9007199254740992.0 /* 2^53: the largest whole number a double holds exactly */

static _Thread_local XLOPER12 g_result;
static _Thread_local XLOPER12 g_cells[MAX_CELLS];
static _Thread_local size_t g_in_p[MAX_CELLS];
static _Thread_local size_t g_in_q[MAX_CELLS];
static _Thread_local size_t g_out[MAX_CELLS];
static XLOPER12 g_info;
static XCHAR g_info_text[32];

/* ---- the host callback ---- */

static Excel12vProc host_callback(void)
{
    static Excel12vProc proc = NULL;
    if (proc == NULL) {
        HMODULE host = GetModuleHandleW(NULL);
        FARPROC found = (host == NULL) ? NULL : GetProcAddress(host, "MdCallBack12");
        if (found != NULL) {
            proc = (Excel12vProc)(void (*)(void))found;
        }
    }
    return proc;
}

static int excel12v(int xlfn, XLOPER12 *result, int count, XLOPER12 **opers)
{
    Excel12vProc proc = host_callback();
    if (proc == NULL) {
        return xlretFailed;
    }
    return proc(xlfn, count, opers, result);
}

/* ---- results ---- */

static XLOPER12 *return_error(int32_t code)
{
    g_result.xltype = xltypeErr;
    g_result.val.err = code;
    return &g_result;
}

static XLOPER12 *return_number(double value)
{
    g_result.xltype = xltypeNum;
    g_result.val.num = value;
    return &g_result;
}

/* A status of the C library gives an Excel error: invalid input and no value are #NUM!. */
static XLOPER12 *return_status(int32_t status)
{
    if (status == RM_COMBINATORICS_INVALID_INPUT || status == RM_COMBINATORICS_OVERFLOW) {
        return return_error(xlerrNum);
    }
    return return_error(xlerrValue);
}

/* A whole number below 2^53 only: a larger value does not fit a cell exactly. */
static XLOPER12 *return_row(const size_t *values, size_t count)
{
    if (count == 0U || count > MAX_CELLS) {
        return return_error(xlerrValue);
    }
    for (size_t i = 0; i < count; i++) {
        if ((double)values[i] >= EXACT_LIMIT) {
            return return_error(xlerrNum);
        }
        g_cells[i].xltype = xltypeNum;
        g_cells[i].val.num = (double)values[i];
    }
    g_result.xltype = xltypeMulti;
    g_result.val.array.lparray = g_cells;
    g_result.val.array.rows = 1;
    g_result.val.array.columns = (int32_t)count;
    return &g_result;
}

/* ---- arguments ---- */

static int32_t read_cells(const XLOPER12 *src, size_t *out, size_t *len)
{
    int32_t code = 0;
    if (src->val.array.rows != 1 && src->val.array.columns != 1) {
        return xlerrValue;
    }
    int64_t n = (int64_t)src->val.array.rows * (int64_t)src->val.array.columns;
    if (n < 1 || n > (int64_t)MAX_CELLS) {
        return xlerrValue;
    }
    for (int64_t i = 0; i < n && code == 0; i++) {
        const XLOPER12 *cell = &src->val.array.lparray[i];
        double v = cell->val.num;
        if ((cell->xltype & TYPE_MASK) != xltypeNum) {
            code = xlerrValue;
        } else if (!(v >= 0.0) || v >= EXACT_LIMIT || v != (double)(uint64_t)v) {
            code = xlerrNum;
        } else {
            out[i] = (size_t)v;
        }
    }
    *len = (size_t)n;
    return code;
}

/* Read a slice into out. Returns 0 for success, else the Excel error code. */
static int32_t read_slice(XLOPER12 *arg, size_t *out, size_t *len)
{
    XLOPER12 coerced;
    XLOPER12 want;
    XLOPER12 *opers[2];
    XLOPER12 *free_args[1];
    int32_t code;

    *len = 0;
    if (arg == NULL) {
        return xlerrValue;
    }
    if ((arg->xltype & TYPE_MASK) == xltypeMulti) {
        return read_cells(arg, out, len);
    }
    memset(&coerced, 0, sizeof coerced);
    memset(&want, 0, sizeof want);
    want.xltype = xltypeInt;
    want.val.w = xltypeMulti;
    opers[0] = arg;
    opers[1] = &want;
    if (excel12v(xlCoerce, &coerced, 2, opers) != xlretSuccess) {
        return xlerrValue;
    }
    code = ((coerced.xltype & TYPE_MASK) == xltypeMulti) ? read_cells(&coerced, out, len) : xlerrValue;
    free_args[0] = &coerced;
    (void)excel12v(xlFree, NULL, 1, free_args);
    return code;
}

/* ---- one helper per shape ---- */

typedef int32_t (*UnarySliceFn)(const size_t *, size_t, size_t *, size_t, rm_combinatorics_detail *);
typedef int32_t (*BinarySliceFn)(const size_t *, size_t, const size_t *, size_t, size_t *, size_t,
                                 rm_combinatorics_detail *);
typedef int32_t (*UnaryU64Fn)(const size_t *, size_t, uint64_t *, rm_combinatorics_detail *);
typedef int32_t (*UnaryI32Fn)(const size_t *, size_t, int32_t *, rm_combinatorics_detail *);

static XLOPER12 *run_unary_slice(UnarySliceFn fn, XLOPER12 *p)
{
    size_t n = 0;
    int32_t code = read_slice(p, g_in_p, &n);
    if (code != 0) {
        return return_error(code);
    }
    int32_t status = fn(g_in_p, n, g_out, MAX_CELLS, NULL);
    return (status == RM_COMBINATORICS_OK) ? return_row(g_out, n) : return_status(status);
}

static XLOPER12 *run_binary_slice(BinarySliceFn fn, XLOPER12 *p, XLOPER12 *q)
{
    size_t n = 0;
    size_t m = 0;
    int32_t code = read_slice(p, g_in_p, &n);
    if (code == 0) {
        code = read_slice(q, g_in_q, &m);
    }
    if (code != 0) {
        return return_error(code);
    }
    int32_t status = fn(g_in_p, n, g_in_q, m, g_out, MAX_CELLS, NULL);
    return (status == RM_COMBINATORICS_OK) ? return_row(g_out, n) : return_status(status);
}

static XLOPER12 *run_unary_u64(UnaryU64Fn fn, XLOPER12 *p)
{
    size_t n = 0;
    uint64_t value = 0;
    int32_t code = read_slice(p, g_in_p, &n);
    if (code != 0) {
        return return_error(code);
    }
    int32_t status = fn(g_in_p, n, &value, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return return_status(status);
    }
    if ((double)value >= EXACT_LIMIT) {
        return return_error(xlerrNum);
    }
    return return_number((double)value);
}

static XLOPER12 *run_unary_i32(UnaryI32Fn fn, XLOPER12 *p)
{
    size_t n = 0;
    int32_t value = 0;
    int32_t code = read_slice(p, g_in_p, &n);
    if (code != 0) {
        return return_error(code);
    }
    int32_t status = fn(g_in_p, n, &value, NULL);
    return (status == RM_COMBINATORICS_OK) ? return_number((double)value) : return_status(status);
}

/* ---- the UDFs: one X-macro row each ---- */

// NOLINTNEXTLINE(bugprone-macro-parentheses): name is pasted into an identifier
#define RM_SIG_unary_slice(name) XLL_EXPORT XLOPER12 *xll_##name(XLOPER12 *p)
// NOLINTNEXTLINE(bugprone-macro-parentheses): name is pasted into an identifier
#define RM_SIG_binary_slice(name) XLL_EXPORT XLOPER12 *xll_##name(XLOPER12 *p, XLOPER12 *q)
// NOLINTNEXTLINE(bugprone-macro-parentheses): name is pasted into an identifier
#define RM_SIG_unary_u64(name) XLL_EXPORT XLOPER12 *xll_##name(XLOPER12 *p)
// NOLINTNEXTLINE(bugprone-macro-parentheses): name is pasted into an identifier
#define RM_SIG_unary_i32(name) XLL_EXPORT XLOPER12 *xll_##name(XLOPER12 *p)
#define RM_CALL_unary_slice(name) return run_unary_slice(rm_combinatorics_##name, p)
#define RM_CALL_binary_slice(name) return run_binary_slice(rm_combinatorics_##name, p, q)
#define RM_CALL_unary_u64(name) return run_unary_u64(rm_combinatorics_##name, p)
#define RM_CALL_unary_i32(name) return run_unary_i32(rm_combinatorics_##name, p)

#define RM_UDF(name, id, shape, types, args, help, h1, h2) RM_SIG_##shape(name);
#include "udf_list.h"
#undef RM_UDF
#define RM_UDF(name, id, shape, types, args, help, h1, h2) \
    RM_SIG_##shape(name) \
    { \
        RM_CALL_##shape(name); \
    }
#include "udf_list.h"
#undef RM_UDF

typedef struct UdfRow {
    const char *procedure;
    const char *types;
    const char *name;
    const char *args;
    const char *help;
    const char *arg_help[2];
} UdfRow;

#define RM_UDF(name, id, shape, types, args, help, h1, h2) \
    {"xll_" #name, types, "COMBINATORICS." id, args, help, {h1, h2}},
static const UdfRow k_rows[] = {
#include "udf_list.h"
};
#undef RM_UDF

/* ---- registration ---- */

typedef struct Text {
    XCHAR chars[MAX_TEXT];
} Text;

/* A counted string. The text is cut at 255 characters. */
static void set_text(XLOPER12 *x, Text *buf, const char *s)
{
    size_t len = (s == NULL) ? 0U : strlen(s);
    if (len > MAX_TEXT - 1U) {
        len = MAX_TEXT - 1U;
    }
    buf->chars[0] = (XCHAR)len;
    for (size_t i = 0; i < len; i++) {
        buf->chars[i + 1U] = (XCHAR)(unsigned char)s[i];
    }
    x->xltype = xltypeStr;
    x->val.str = buf->chars;
}

static int register_row(const UdfRow *row, const XLOPER12 *module)
{
    static Text texts[MAX_ARGS];
    XLOPER12 args[MAX_ARGS];
    XLOPER12 *ptrs[MAX_ARGS];
    XLOPER12 result;
    int nargs = (row->arg_help[1] != NULL) ? 2 : 1;
    int count = 10 + nargs;

    memset(args, 0, sizeof args);
    args[0] = *module;
    set_text(&args[1], &texts[1], row->procedure);
    set_text(&args[2], &texts[2], row->types);
    set_text(&args[3], &texts[3], row->name);
    set_text(&args[4], &texts[4], row->args);
    args[5].xltype = xltypeNum;
    args[5].val.num = 1.0;
    set_text(&args[6], &texts[6], "ricemath combinatorics");
    args[7].xltype = xltypeMissing;
    args[8].xltype = xltypeMissing;
    set_text(&args[9], &texts[9], row->help);
    for (int i = 0; i < nargs; i++) {
        set_text(&args[10 + i], &texts[10 + i], row->arg_help[i]);
    }
    for (int i = 0; i < count; i++) {
        ptrs[i] = &args[i];
    }
    memset(&result, 0, sizeof result);
    return excel12v(xlfRegister, &result, count, ptrs) == xlretSuccess;
}

XLL_EXPORT int xlAutoOpen(void);
XLL_EXPORT int xlAutoClose(void);
XLL_EXPORT XLOPER12 *xlAddInManagerInfo12(const XLOPER12 *action);

XLL_EXPORT int xlAutoOpen(void)
{
    XLOPER12 module;
    XLOPER12 *name_args[1] = {NULL};
    int ok = 1;

    if (host_callback() == NULL) {
        return 0;
    }
    memset(&module, 0, sizeof module);
    if (excel12v(xlGetName, &module, 0, name_args) != xlretSuccess) {
        return 0;
    }
    for (size_t i = 0; i < sizeof k_rows / sizeof k_rows[0]; i++) {
        if (!register_row(&k_rows[i], &module)) {
            ok = 0;
        }
    }
    name_args[0] = &module;
    (void)excel12v(xlFree, NULL, 1, name_args);
    return ok;
}

XLL_EXPORT int xlAutoClose(void)
{
    return 1;
}

XLL_EXPORT XLOPER12 *xlAddInManagerInfo12(const XLOPER12 *action)
{
    static const char title[] = "ricemath combinatorics";
    if (action != NULL && (action->xltype & TYPE_MASK) == xltypeNum && action->val.num == 1.0) {
        size_t len = sizeof title - 1U;
        if (len > sizeof g_info_text / sizeof g_info_text[0] - 1U) {
            len = sizeof g_info_text / sizeof g_info_text[0] - 1U;
        }
        g_info_text[0] = (XCHAR)len;
        for (size_t i = 0; i < len; i++) {
            g_info_text[i + 1U] = (XCHAR)(unsigned char)title[i];
        }
        g_info.xltype = xltypeStr;
        g_info.val.str = g_info_text;
    } else {
        g_info.xltype = xltypeErr;
        g_info.val.err = xlerrValue;
    }
    return &g_info;
}
