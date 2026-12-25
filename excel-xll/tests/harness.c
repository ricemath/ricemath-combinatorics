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

// NOLINTNEXTLINE(bugprone-suspicious-include): the replay is one unit with the harness
#include "replay.c"

/* Every C export of ricemath_combinatorics.h (none takes a callback). Each one has a UDF row with the same name. */
static const char *const k_exports[] = {
    "permutation_rank", "permutation_unrank", "next_permutation", "inverse", "compose", "inversions",
    "is_even", "cycle_type", "order", "combination_rank", "combination_unrank", "next_combination",
    "gray_encode", "gray_decode", "set_partition_rank", "set_partition_unrank", "next_set_partition",
    "next_integer_partition", "least_rotation", "next_necklace", "necklace_count", "bracelet_count",
    "prufer_encode", "prufer_decode"};

static void check_exports(void)
{
    size_t rows = sizeof k_expect / sizeof k_expect[0];
    char proc[MAX_NAME];
    for (size_t i = 0; i < sizeof k_exports / sizeof k_exports[0]; i++) {
        int found = 0;
        (void)snprintf(proc, sizeof proc, "xll_%s", k_exports[i]);
        for (size_t j = 0; j < rows; j++) {
            found += (strcmp(k_expect[j].procedure, proc) == 0);
        }
        if (found != 1) {
            (void)printf("FAIL: the C export %s has no UDF row\n", k_exports[i]);
            check(0, "every C export has a UDF row");
        }
    }
    check(rows == sizeof k_exports / sizeof k_exports[0], "no UDF row without a C export");
}

static void expect_row(const XLOPER12 *r, const size_t *want, size_t n, const char *what)
{
    check(row_matches(r, want, n), what);
}

static void expect_num(const XLOPER12 *r, double want, const char *what)
{
    check(r != NULL && r->xltype == xltypeNum && same_bits(r->val.num, want), what);
}

static RpAny udf_ptr(HMODULE xll, const char *name)
{
    RpAny f = (RpAny)GetProcAddress(xll, name);
    check(f != NULL, name);
    return f;
}

typedef XLOPER12 *(*UdfQB)(XLOPER12 *, double);
typedef XLOPER12 *(*UdfBQ)(double, XLOPER12 *);
typedef XLOPER12 *(*UdfB)(double);
typedef XLOPER12 *(*UdfBB)(double, double);
typedef XLOPER12 *(*UdfBBB)(double, double, double);
typedef XLOPER12 *(*UdfBQBB)(double, XLOPER12 *, double, double);
typedef XLOPER12 *(*UdfQBB)(XLOPER12 *, double, double);

/* The UDFs that take a permutation, a combination or a growth string. */
static void check_arithmetic_combination(HMODULE xll)
{
    XLOPER12 cells[MAX_CELLS];
    const double pv[4] = {2.0, 0.0, 1.0, 3.0};
    const double items[3] = {0.0, 2.0, 4.0};
    const double next_items[3] = {0.0, 1.0, 4.0};
    size_t p[4];
    size_t it[3];
    size_t want[4];
    size_t count = 0;
    int32_t has_next = 0;
    rm_combinatorics_u128 big = {0, 0};
    XLOPER12 xp = make_row(cells, pv, 4);
    XLOPER12 xi;
    to_sizes(pv, p, 4);

    check(rm_combinatorics_cycle_type(p, 4, want, 4, &count, NULL) == RM_COMBINATORICS_OK, "C cycle_type");
    expect_row(((UdfQB)udf_ptr(xll, "xll_cycle_type"))(&xp, 4.0), want, count, "cycle_type bits");
    check(is_error(((UdfQB)udf_ptr(xll, "xll_cycle_type"))(&xp, 0.0), xlerrValue), "cycle_type empty buffer is #VALUE!");
    check(rm_combinatorics_order(p, 4, &big, NULL) == RM_COMBINATORICS_OK, "C order");
    expect_num(((Udf1)udf_ptr(xll, "xll_order"))(&xp), (double)big.lo, "order bits");

    to_sizes(items, it, 3);
    xi = make_row(cells, items, 3);
    check(rm_combinatorics_combination_rank(5, it, 3, &big, NULL) == RM_COMBINATORICS_OK, "C combination_rank");
    expect_num(((UdfBQ)udf_ptr(xll, "xll_combination_rank"))(5.0, &xi), (double)big.lo, "combination_rank bits");
    check(is_error(((UdfBQ)udf_ptr(xll, "xll_combination_rank"))(2.0, &xi), xlerrNum),
          "combination_rank invalid input is #NUM!");
    check(rm_combinatorics_combination_unrank(5, big, want, 3, NULL) == RM_COMBINATORICS_OK, "C combination_unrank");
    expect_row(((UdfBBB)udf_ptr(xll, "xll_combination_unrank"))(5.0, (double)big.lo, 3.0), want, 3,
               "combination_unrank bits");
    check(is_error(((UdfBBB)udf_ptr(xll, "xll_combination_unrank"))(5.0, -1.0, 3.0), xlerrNum),
          "combination_unrank negative rank is #NUM!");

    xi = make_row(cells, next_items, 3);
    to_sizes(next_items, it, 3);
    check(rm_combinatorics_next_combination(5, it, 3, &has_next, NULL) == RM_COMBINATORICS_OK && has_next == 1,
          "C next_combination");
    expect_row(((UdfBQ)udf_ptr(xll, "xll_next_combination"))(5.0, &xi), it, 3, "next_combination bits");
    {
        const double last[3] = {2.0, 3.0, 4.0};
        XLOPER12 xl = make_row(cells, last, 3);
        check(is_error(((UdfBQ)udf_ptr(xll, "xll_next_combination"))(5.0, &xl), xlerrNum),
              "next_combination after the last is #NUM!");
    }
}

/* The UDFs of gray, necklace, partition, permutation and tree. */
static void check_other_udfs(HMODULE xll)
{
    XLOPER12 cells[MAX_CELLS];
    XLOPER12 x;
    uint64_t g = 0;
    size_t idx = 0;
    size_t want[8];
    size_t buf[8];
    int32_t has_next = 0;
    size_t new_len = 0;
    rm_combinatorics_u128 big = {0, 0};

    check(rm_combinatorics_gray_encode(6, &g, NULL) == RM_COMBINATORICS_OK, "C gray_encode");
    expect_num(((UdfB)udf_ptr(xll, "xll_gray_encode"))(6.0), (double)g, "gray_encode bits");
    check(is_error(((UdfB)udf_ptr(xll, "xll_gray_encode"))(-1.0), xlerrNum), "gray_encode negative is #NUM!");
    check(is_error(((UdfB)udf_ptr(xll, "xll_gray_decode"))(9007199254740992.0), xlerrNum),
          "gray_decode of 2^53 is #NUM!");
    check(rm_combinatorics_gray_decode(5, &g, NULL) == RM_COMBINATORICS_OK, "C gray_decode");
    expect_num(((UdfB)udf_ptr(xll, "xll_gray_decode"))(5.0), (double)g, "gray_decode bits");

    {
        const double rot[4] = {2.0, 1.0, 0.0, 1.0};
        const uint64_t rot64[4] = {2, 1, 0, 1};
        x = make_row(cells, rot, 4);
        check(rm_combinatorics_least_rotation(rot64, 4, &idx, NULL) == RM_COMBINATORICS_OK, "C least_rotation");
        expect_num(((Udf1)udf_ptr(xll, "xll_least_rotation"))(&x), (double)idx, "least_rotation bits");
    }
    check(rm_combinatorics_necklace_count(4, 2, &big, NULL) == RM_COMBINATORICS_OK, "C necklace_count");
    expect_num(((UdfBB)udf_ptr(xll, "xll_necklace_count"))(4.0, 2.0), (double)big.lo, "necklace_count bits");
    check(rm_combinatorics_bracelet_count(4, 2, &big, NULL) == RM_COMBINATORICS_OK, "C bracelet_count");
    expect_num(((UdfBB)udf_ptr(xll, "xll_bracelet_count"))(4.0, 2.0), (double)big.lo, "bracelet_count bits");
    {
        const double nk[3] = {0.0, 0.0, 1.0};
        x = make_row(cells, nk, 3);
        to_sizes(nk, buf, 3);
        check(rm_combinatorics_next_necklace(2, buf, 3, &has_next, NULL) == RM_COMBINATORICS_OK && has_next == 1,
              "C next_necklace");
        expect_row(((UdfBQ)udf_ptr(xll, "xll_next_necklace"))(2.0, &x), buf, 3, "next_necklace bits");
    }
    {
        const double gs[4] = {0.0, 1.0, 0.0, 2.0};
        x = make_row(cells, gs, 4);
        to_sizes(gs, buf, 4);
        check(rm_combinatorics_set_partition_rank(buf, 4, &big, NULL) == RM_COMBINATORICS_OK, "C set_partition_rank");
        expect_num(((Udf1)udf_ptr(xll, "xll_set_partition_rank"))(&x), (double)big.lo, "set_partition_rank bits");
        check(rm_combinatorics_set_partition_unrank(big, want, 4, NULL) == RM_COMBINATORICS_OK,
              "C set_partition_unrank");
        expect_row(((UdfBB)udf_ptr(xll, "xll_set_partition_unrank"))((double)big.lo, 4.0), want, 4,
                   "set_partition_unrank bits");
        check(rm_combinatorics_next_set_partition(buf, 4, &has_next, NULL) == RM_COMBINATORICS_OK && has_next == 1,
              "C next_set_partition");
        x = make_row(cells, gs, 4);
        expect_row(((Udf1)udf_ptr(xll, "xll_next_set_partition"))(&x), buf, 4, "next_set_partition bits");
    }
    {
        const double parts[3] = {3.0, 1.0, 1.0};
        x = make_row(cells, parts, 3);
        to_sizes(parts, buf, 3);
        check(rm_combinatorics_next_integer_partition(buf, 3, 3, &new_len, &has_next, NULL) == RM_COMBINATORICS_OK &&
                  has_next == 1,
              "C next_integer_partition");
        expect_row(((UdfQB)udf_ptr(xll, "xll_next_integer_partition"))(&x, 3.0), buf, new_len,
                   "next_integer_partition bits");
    }
    {
        const double pv[4] = {0.0, 1.0, 2.0, 3.0};
        uint64_t perm[4] = {0, 1, 2, 3};
        x = make_row(cells, pv, 4);
        check(rm_combinatorics_next_permutation(perm, 4, &has_next, NULL) == RM_COMBINATORICS_OK && has_next == 1,
              "C next_permutation");
        for (size_t i = 0; i < 4; i++) {
            want[i] = (size_t)perm[i];
        }
        expect_row(((Udf1)udf_ptr(xll, "xll_next_permutation"))(&x), want, 4, "next_permutation bits");
    }
}

/* The permutation rank and unrank: a round trip through the C library, then the same through the UDFs. */
static void check_permutation_udfs(HMODULE xll)
{
    {
        size_t pperm[4] = {2, 0, 3, 1};
        const double pvals[4] = {2.0, 0.0, 3.0, 1.0};
        XLOPER12 pcells[MAX_CELLS];
        rm_combinatorics_u128 prank = {0, 0};
        size_t pback[4];
        XLOPER12 pxp = make_row(pcells, pvals, 4);
        check(rm_combinatorics_permutation_rank(pperm, 4, &prank, NULL) == RM_COMBINATORICS_OK,
              "C permutation_rank");
        check(rm_combinatorics_permutation_unrank(prank, pback, 4, NULL) == RM_COMBINATORICS_OK
                  && memcmp(pback, pperm, sizeof pperm) == 0,
              "C permutation_unrank round trip");
        expect_num(((Udf1)udf_ptr(xll, "xll_permutation_rank"))(&pxp), (double)prank.lo,
                   "permutation_rank bits");
        expect_row(((UdfBB)udf_ptr(xll, "xll_permutation_unrank"))((double)prank.lo, 4.0), pperm, 4,
                   "permutation_unrank bits");
        {
            const double dup[4] = {0.0, 0.0, 2.0, 3.0};
            XLOPER12 pxd = make_row(pcells, dup, 4);
            check(is_error(((Udf1)udf_ptr(xll, "xll_permutation_rank"))(&pxd), xlerrNum),
                  "permutation_rank of a repeated position is #NUM!");
        }
        check(is_error(((UdfBB)udf_ptr(xll, "xll_permutation_unrank"))(-1.0, 4.0), xlerrNum),
              "permutation_unrank negative rank is #NUM!");
    }
}

/* The Pruefer UDFs: the code of a tree and the tree of a code. */
static void check_prufer(HMODULE xll)
{
    XLOPER12 cells[MAX_CELLS];
    const double edges[8] = {0.0, 1.0, 1.0, 2.0, 1.0, 3.0, 3.0, 4.0};
    const double code[3] = {1.0, 1.0, 3.0};
    size_t e[8];
    size_t c[3];
    size_t work[8];
    size_t want[8];
    XLOPER12 x = make_row(cells, edges, 8);

    to_sizes(edges, e, 8);
    check(rm_combinatorics_prufer_encode(5, e, 8, work, 5, want, 3, NULL) == RM_COMBINATORICS_OK, "C prufer_encode");
    expect_row(((UdfBQBB)udf_ptr(xll, "xll_prufer_encode"))(5.0, &x, 5.0, 3.0), want, 3, "prufer_encode bits");
    check(is_error(((UdfBQBB)udf_ptr(xll, "xll_prufer_encode"))(5.0, &x, 2.0, 3.0), xlerrValue),
          "prufer_encode small work buffer is #VALUE!");
    x = make_row(cells, code, 3);
    to_sizes(code, c, 3);
    check(rm_combinatorics_prufer_decode(c, 3, work, 5, want, 8, NULL) == RM_COMBINATORICS_OK, "C prufer_decode");
    expect_row(((UdfQBB)udf_ptr(xll, "xll_prufer_decode"))(&x, 5.0, 8.0), want, 8, "prufer_decode bits");
}

static void check_new_udfs(HMODULE xll)
{
    check_arithmetic_combination(xll);
    check_other_udfs(xll);
    check_permutation_udfs(xll);
    check_prufer(xll);
}

// NOLINTNEXTLINE(bugprone-suspicious-include): the document check is one unit with the harness
#include "docs.c"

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
        check_new_udfs(xll);
        check_exports();
        docs_run(xll);
        if (argc > 2) {
            check(replay_run(xll, argv[2]) == 0, "the replay of the results file");
        }
    }
    check(g_free_count == g_coerce_count + g_name_count, "every host result is freed");
    (void)printf("harness: %d checks, %d failures, %llu registrations\n", g_checks, g_failures,
                 (unsigned long long)g_reg_count);
    return (g_failures == 0) ? 0 : 1;
}
