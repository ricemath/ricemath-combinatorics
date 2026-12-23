/* A console harness for the XLL. It plays the host: it exports MdCallBack12, records the
 * registrations, then calls each UDF and compares the bits with the C library.
 * Usage: harness.exe <xll> [results.tsv] [fixtures dir] */
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <windows.h>

#include "ricemath_combinatorics.h"
#include "xll_abi.h"

#define XLL_EXPORT __declspec(dllexport)
#define MAX_REG 64U
#define MAX_NAME 128U
#define MAX_CELLS 16U
#define TYPE_MASK 0x0FFFU

typedef struct Registration {
    char procedure[MAX_NAME];
    char types[MAX_NAME];
    char name[MAX_NAME];
} Registration;

static Registration g_reg[MAX_REG];
static size_t g_reg_count;
static int g_coerce_count;
static int g_name_count;
static int g_free_count;
static int g_failures;
static int g_checks;

static XCHAR g_module_text[16];
static XLOPER12 g_coerce_cells[1];

static void check(int ok, const char *what)
{
    g_checks++;
    if (!ok) {
        g_failures++;
        (void)printf("FAIL: %s\n", what);
    }
}

static void to_ascii(const XLOPER12 *x, char *out, size_t cap)
{
    size_t len = 0;
    out[0] = '\0';
    if ((x->xltype & TYPE_MASK) != xltypeStr || x->val.str == NULL) {
        return;
    }
    len = x->val.str[0];
    if (len > cap - 1U) {
        len = cap - 1U;
    }
    for (size_t i = 0; i < len; i++) {
        out[i] = (char)x->val.str[i + 1U];
    }
    out[len] = '\0';
}

/* ---- the host callback ---- */

XLL_EXPORT int MdCallBack12(int xlfn, int count, XLOPER12 **opers, XLOPER12 *result);

XLL_EXPORT int MdCallBack12(int xlfn, int count, XLOPER12 **opers, XLOPER12 *result)
{
    if (xlfn == xlfRegister) {
        if (count < 10 || g_reg_count >= MAX_REG) {
            return xlretFailed;
        }
        to_ascii(opers[1], g_reg[g_reg_count].procedure, MAX_NAME);
        to_ascii(opers[2], g_reg[g_reg_count].types, MAX_NAME);
        to_ascii(opers[3], g_reg[g_reg_count].name, MAX_NAME);
        g_reg_count++;
        result->xltype = xltypeNum;
        result->val.num = 1.0;
        return xlretSuccess;
    }
    if (xlfn == xlGetName) {
        static const char module[] = "harness.exe";
        g_module_text[0] = (XCHAR)(sizeof module - 1U);
        for (size_t i = 0; i < sizeof module - 1U; i++) {
            g_module_text[i + 1U] = (XCHAR)(unsigned char)module[i];
        }
        result->xltype = xltypeStr;
        result->val.str = g_module_text;
        g_name_count++;
        return xlretSuccess;
    }
    if (xlfn == xlCoerce) {
        if (count != 2 || (opers[0]->xltype & TYPE_MASK) != xltypeNum) {
            return xlretFailed;
        }
        g_coerce_cells[0] = *opers[0];
        result->xltype = xltypeMulti;
        result->val.array.lparray = g_coerce_cells;
        result->val.array.rows = 1;
        result->val.array.columns = 1;
        g_coerce_count++;
        return xlretSuccess;
    }
    if (xlfn == xlFree) {
        g_free_count++;
        return xlretSuccess;
    }
    return xlretFailed;
}

/* ---- the UDF list: the same rows as the XLL ---- */

typedef struct Expect {
    const char *procedure;
    const char *types;
    const char *name;
} Expect;

#define RM_UDF(name, id, shape, types, args, help, h1, h2, h3, h4) {"xll_" #name, types, "COMBINATORICS." id},
static const Expect k_expect[] = {
#include "udf_list.h"
};
#undef RM_UDF

typedef XLOPER12 *(*Udf1)(XLOPER12 *);
typedef XLOPER12 *(*Udf2)(XLOPER12 *, XLOPER12 *);

static XLOPER12 make_row(XLOPER12 *cells, const double *values, int count)
{
    XLOPER12 x;
    memset(&x, 0, sizeof x);
    for (int i = 0; i < count; i++) {
        cells[i].xltype = xltypeNum;
        cells[i].val.num = values[i];
    }
    x.xltype = xltypeMulti;
    x.val.array.lparray = cells;
    x.val.array.rows = 1;
    x.val.array.columns = count;
    return x;
}

static int same_bits(double a, double b)
{
    uint64_t x = 0;
    uint64_t y = 0;
    (void)memcpy(&x, &a, sizeof x);
    (void)memcpy(&y, &b, sizeof y);
    return x == y;
}

static int is_error(const XLOPER12 *r, int32_t code)
{
    return r != NULL && r->xltype == xltypeErr && r->val.err == code;
}

static void to_sizes(const double *v, size_t *out, size_t n)
{
    for (size_t i = 0; i < n; i++) {
        out[i] = (size_t)v[i];
    }
}

static int row_matches(const XLOPER12 *r, const size_t *want, size_t n)
{
    if (r == NULL || r->xltype != xltypeMulti || r->val.array.rows != 1 ||
        (size_t)r->val.array.columns != n) {
        return 0;
    }
    for (size_t i = 0; i < n; i++) {
        if (!same_bits(r->val.array.lparray[i].val.num, (double)want[i])) {
            return 0;
        }
    }
    return 1;
}

static void check_registration(void)
{
    size_t n = sizeof k_expect / sizeof k_expect[0];
    check(g_reg_count == n, "every row registered once (count)");
    for (size_t i = 0; i < n; i++) {
        int found = 0;
        for (size_t j = 0; j < g_reg_count; j++) {
            if (strcmp(g_reg[j].name, k_expect[i].name) == 0) {
                found++;
                check(strcmp(g_reg[j].types, k_expect[i].types) == 0, "type text");
                check(strcmp(g_reg[j].procedure, k_expect[i].procedure) == 0, "procedure name");
            }
        }
        check(found == 1, k_expect[i].name);
    }
}

static void check_udfs(HMODULE xll)
{
    XLOPER12 cells_p[MAX_CELLS];
    XLOPER12 cells_q[MAX_CELLS];
    const double pv[4] = {2.0, 0.0, 1.0, 3.0};
    const double qv[4] = {1.0, 2.0, 3.0, 0.0};
    const double bad[3] = {0.0, 0.0, 1.0};
    const double bad4[4] = {0.0, 0.0, 1.0, 2.0};
    const double ok2[2] = {0.0, 1.0};
    const double neg[2] = {-1.0, 0.0};
    const double frac[2] = {0.5, 0.0};
    size_t p[4];
    size_t q[4];
    size_t want[4];
    uint64_t inv = 0;
    int32_t even = 0;
    XLOPER12 xp = make_row(cells_p, pv, 4);
    XLOPER12 xq;
    XLOPER12 xbad = make_row(cells_q, bad, 3);
    Udf1 f_inverse = (Udf1)(void (*)(void))GetProcAddress(xll, "xll_inverse");
    Udf2 f_compose = (Udf2)(void (*)(void))GetProcAddress(xll, "xll_compose");
    Udf1 f_inversions = (Udf1)(void (*)(void))GetProcAddress(xll, "xll_inversions");
    Udf1 f_is_even = (Udf1)(void (*)(void))GetProcAddress(xll, "xll_is_even");
    const XLOPER12 *r;

    check(f_inverse != NULL && f_compose != NULL && f_inversions != NULL && f_is_even != NULL,
          "UDF exports found");
    if (f_inverse == NULL || f_compose == NULL || f_inversions == NULL || f_is_even == NULL) {
        return;
    }
    to_sizes(pv, p, 4);
    to_sizes(qv, q, 4);

    check(rm_combinatorics_inverse(p, 4, want, 4, NULL) == RM_COMBINATORICS_OK, "C inverse");
    r = f_inverse(&xp);
    check(row_matches(r, want, 4), "inverse bits");
    check(is_error(f_inverse(&xbad), xlerrNum), "inverse invalid input is #NUM!");

    xq = make_row(cells_q, qv, 4);
    check(rm_combinatorics_compose(p, 4, q, 4, want, 4, NULL) == RM_COMBINATORICS_OK, "C compose");
    r = f_compose(&xp, &xq);
    check(row_matches(r, want, 4), "compose bits");
    xbad = make_row(cells_q, bad4, 4);
    check(is_error(f_compose(&xp, &xbad), xlerrNum), "compose invalid input is #NUM!");

    check(rm_combinatorics_inversions(p, 4, &inv, NULL) == RM_COMBINATORICS_OK, "C inversions");
    r = f_inversions(&xp);
    check(r != NULL && r->xltype == xltypeNum && same_bits(r->val.num, (double)inv), "inversions bits");
    xbad = make_row(cells_q, bad, 3);
    check(is_error(f_inversions(&xbad), xlerrNum), "inversions invalid input is #NUM!");

    check(rm_combinatorics_is_even(p, 4, &even, NULL) == RM_COMBINATORICS_OK, "C is_even");
    r = f_is_even(&xp);
    check(r != NULL && r->xltype == xltypeNum && same_bits(r->val.num, (double)even), "is_even bits");
    xbad = make_row(cells_q, bad, 3);
    check(is_error(f_is_even(&xbad), xlerrNum), "is_even invalid input is #NUM!");

    /* Edge cases: a negative number, a fraction, a text cell, a scalar that Excel coerces. */
    xbad = make_row(cells_q, neg, 2);
    check(is_error(f_is_even(&xbad), xlerrNum), "negative cell is #NUM!");
    xbad = make_row(cells_q, frac, 2);
    check(is_error(f_is_even(&xbad), xlerrNum), "fraction cell is #NUM!");
    xbad = make_row(cells_q, ok2, 2);
    xbad.val.array.lparray[1].xltype = xltypeStr;
    check(is_error(f_is_even(&xbad), xlerrValue), "text cell is #VALUE!");
    {
        XLOPER12 scalar;
        int before = g_coerce_count;
        memset(&scalar, 0, sizeof scalar);
        scalar.xltype = xltypeNum;
        scalar.val.num = 0.0;
        r = f_inversions(&scalar);
        check(r != NULL && r->xltype == xltypeNum && r->val.num == 0.0, "scalar input through xlCoerce");
        check(g_coerce_count == before + 1, "xlCoerce called once");
    }
}

int main(int argc, char **argv)
{
    HMODULE xll;
    int (*open_fn)(void);

    if (argc < 2) {
        (void)printf("usage: harness.exe <xll> [results.tsv] [fixtures dir]\n");
        return 2;
    }
    xll = LoadLibraryA(argv[1]);
    check(xll != NULL, "the XLL loads");
    if (xll == NULL) {
        (void)printf("harness: %d checks, %d failures\n", g_checks, g_failures);
        return 1;
    }
    open_fn = (int (*)(void))(void (*)(void))GetProcAddress(xll, "xlAutoOpen");
    check(open_fn != NULL, "xlAutoOpen is exported");
    if (open_fn != NULL) {
        check(open_fn() == 1, "xlAutoOpen returns 1");
        check_registration();
        check_udfs(xll);
    }
    check(g_free_count == g_coerce_count + g_name_count, "every host result is freed");
    (void)printf("harness: %d checks, %d failures, %llu registrations\n", g_checks, g_failures,
                 (unsigned long long)g_reg_count);
    return (g_failures == 0) ? 0 : 1;
}
