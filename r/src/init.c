/* .Call wrappers of the R package. Each one calls one function of the C library. */
#include <R.h>
#include <Rinternals.h>
#include <R_ext/Rdynload.h>
#include <math.h>
#include <string.h>

#include "ricemath_combinatorics.h"

typedef rm_combinatorics_u128 u128;
typedef rm_combinatorics_detail detail_t;

/* Build list(status, name, reason, value). */
static SEXP result(int32_t status, const detail_t *d, SEXP value) {
    SEXP out = PROTECT(allocVector(VECSXP, 4));
    SET_VECTOR_ELT(out, 0, ScalarInteger(status));
    SET_VECTOR_ELT(out, 1, mkString(status == 0 ? "" : d->name));
    SET_VECTOR_ELT(out, 2, mkString(status == 0 ? "" : d->reason));
    SET_VECTOR_ELT(out, 3, value);
    UNPROTECT(1);
    return out;
}

static SEXP bad(const char *name, const char *reason) {
    detail_t d;
    memset(&d, 0, sizeof d);
    d.kind = RM_COMBINATORICS_INVALID_INPUT;
    strncpy(d.name, name, sizeof d.name - 1);
    strncpy(d.reason, reason, sizeof d.reason - 1);
    return result(RM_COMBINATORICS_INVALID_INPUT, &d, R_NilValue);
}

/* A whole number from R, exact below 2^53. Returns 0 when the value is not valid. */
static int whole(double v, uint64_t *out) {
    if (!(v >= 0.0) || v > 9007199254740992.0 || v != floor(v)) { return 0; }
    *out = (uint64_t)v;
    return 1;
}

static int to_size(SEXP x, size_t *out) {
    uint64_t v = 0;
    if (length(x) != 1 || !whole(asReal(x), &v)) { return 0; }
    *out = (size_t)v;
    return 1;
}

/* Copy an R numeric vector into a buffer of the given capacity (at least one item). */
static uint64_t *vec64(SEXP x, size_t cap) {
    size_t n = (size_t)length(x);
    uint64_t *b = (uint64_t *)R_alloc(cap > n ? cap + 1 : n + 1, sizeof(uint64_t));
    SEXP d = PROTECT(coerceVector(x, REALSXP));
    int ok = 1;
    for (size_t i = 0; i < n; i++) {
        ok = ok && whole(REAL(d)[i], &b[i]);
    }
    UNPROTECT(1);
    return ok ? b : NULL;
}

static size_t *vecsz(SEXP x, size_t cap) {
    size_t n = (size_t)length(x);
    size_t *b = (size_t *)R_alloc((cap > n ? cap : n) + 1, sizeof(size_t));
    uint64_t *t = vec64(x, 0);
    if (t == NULL) { return NULL; }
    for (size_t i = 0; i < n; i++) { b[i] = (size_t)t[i]; }
    return b;
}

static SEXP out_vec(const size_t *b, size_t n) {
    SEXP v = PROTECT(allocVector(REALSXP, (R_xlen_t)n));
    for (size_t i = 0; i < n; i++) { REAL(v)[i] = (double)b[i]; }
    UNPROTECT(1);
    return v;
}

static SEXP out_vec64(const uint64_t *b, size_t n) {
    SEXP v = PROTECT(allocVector(REALSXP, (R_xlen_t)n));
    for (size_t i = 0; i < n; i++) { REAL(v)[i] = (double)b[i]; }
    UNPROTECT(1);
    return v;
}

static SEXP u128_string(u128 v) {
    uint32_t limb[4];
    char buf[48];
    int pos = 47;
    limb[0] = (uint32_t)v.lo; limb[1] = (uint32_t)(v.lo >> 32);
    limb[2] = (uint32_t)v.hi; limb[3] = (uint32_t)(v.hi >> 32);
    buf[pos] = '\0';
    do {
        uint64_t rem = 0;
        for (int i = 3; i >= 0; i--) {
            uint64_t cur = (rem << 32) | limb[i];
            limb[i] = (uint32_t)(cur / 10U);
            rem = cur % 10U;
        }
        buf[--pos] = (char)('0' + rem);
    } while (limb[0] | limb[1] | limb[2] | limb[3]);
    return mkString(buf + pos);
}

/* Parse a decimal string into a 128-bit value. Returns 0 when it is not valid. */
static int parse_u128(SEXP s, u128 *out) {
    if (TYPEOF(s) != STRSXP || length(s) != 1 || STRING_ELT(s, 0) == NA_STRING) { return 0; }
    const char *t = CHAR(STRING_ELT(s, 0));
    uint32_t limb[4] = {0, 0, 0, 0};
    if (*t == '\0') { return 0; }
    for (; *t != '\0'; t++) {
        if (*t < '0' || *t > '9') { return 0; }
        uint64_t carry = (uint64_t)(*t - '0');
        for (int i = 0; i < 4; i++) {
            uint64_t cur = (uint64_t)limb[i] * 10U + carry;
            limb[i] = (uint32_t)cur;
            carry = cur >> 32;
        }
        if (carry != 0) { return 0; }
    }
    out->lo = (uint64_t)limb[0] | ((uint64_t)limb[1] << 32);
    out->hi = (uint64_t)limb[2] | ((uint64_t)limb[3] << 32);
    return 1;
}

static SEXP u64_string(uint64_t v) {
    char buf[32];
    int pos = 31;
    buf[pos] = '\0';
    do { buf[--pos] = (char)('0' + v % 10U); v /= 10U; } while (v != 0);
    return mkString(buf + pos);
}

#define BAD_IN() return bad("input", "not a whole number in range")

/* Functions that take a permutation and give a 128-bit value. */
#define P_U128(NAME, FN) \
    SEXP NAME(SEXP p) { \
        size_t n = (size_t)length(p); size_t *b = vecsz(p, 0); u128 o = {0, 0}; detail_t d; \
        if (b == NULL) { BAD_IN(); } \
        int32_t st = FN(b, n, &o, &d); \
        return result(st, &d, st == 0 ? u128_string(o) : R_NilValue); \
    }
P_U128(rc_permutation_rank, rm_combinatorics_permutation_rank)
P_U128(rc_order, rm_combinatorics_order)
P_U128(rc_set_partition_rank, rm_combinatorics_set_partition_rank)

/* Functions with a rank and a length that give a vector. */
#define RANK_VEC(NAME, FN) \
    SEXP NAME(SEXP rank, SEXP len) { \
        size_t n = 0; u128 r; detail_t d; \
        if (!parse_u128(rank, &r) || !to_size(len, &n)) { BAD_IN(); } \
        size_t *b = (size_t *)R_alloc(n + 1, sizeof(size_t)); \
        int32_t st = FN(r, b, n, &d); \
        return result(st, &d, st == 0 ? out_vec(b, n) : R_NilValue); \
    }
RANK_VEC(rc_permutation_unrank, rm_combinatorics_permutation_unrank)
RANK_VEC(rc_set_partition_unrank, rm_combinatorics_set_partition_unrank)

SEXP rc_next_permutation(SEXP items) {
    size_t n = (size_t)length(items); uint64_t *b = vec64(items, 0); int32_t has = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    int32_t st = rm_combinatorics_next_permutation(b, n, &has, &d);
    if (st != 0) { return result(st, &d, R_NilValue); }
    return result(st, &d, has ? out_vec64(b, n) : R_NilValue);
}

/* Functions with a growth string or items, a step that may end, and no other argument. */
SEXP rc_next_set_partition(SEXP items) {
    size_t n = (size_t)length(items); size_t *b = vecsz(items, 0); int32_t has = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    int32_t st = rm_combinatorics_next_set_partition(b, n, &has, &d);
    return result(st, &d, st == 0 && has ? out_vec(b, n) : R_NilValue);
}

SEXP rc_next_combination(SEXP nn, SEXP items) {
    size_t n = 0; size_t k = (size_t)length(items); size_t *b = vecsz(items, 0); int32_t has = 0; detail_t d;
    if (b == NULL || !to_size(nn, &n)) { BAD_IN(); }
    int32_t st = rm_combinatorics_next_combination(n, b, k, &has, &d);
    return result(st, &d, st == 0 && has ? out_vec(b, k) : R_NilValue);
}

SEXP rc_next_necklace(SEXP kk, SEXP items) {
    size_t k = 0; size_t n = (size_t)length(items); size_t *b = vecsz(items, 0); int32_t has = 0; detail_t d;
    if (b == NULL || !to_size(kk, &k)) { BAD_IN(); }
    int32_t st = rm_combinatorics_next_necklace(k, b, n, &has, &d);
    return result(st, &d, st == 0 && has ? out_vec(b, n) : R_NilValue);
}

SEXP rc_next_integer_partition(SEXP parts) {
    size_t len = (size_t)length(parts); size_t total = 0;
    size_t *probe = vecsz(parts, 0); size_t nl = 0; int32_t has = 0; detail_t d;
    if (probe == NULL) { BAD_IN(); }
    for (size_t i = 0; i < len; i++) { total += probe[i]; }
    size_t *b = vecsz(parts, total);
    size_t cap = total > len ? total : len;
    int32_t st = rm_combinatorics_next_integer_partition(b, cap, len, &nl, &has, &d);
    return result(st, &d, st == 0 && has ? out_vec(b, nl) : R_NilValue);
}

SEXP rc_inverse(SEXP p) {
    size_t n = (size_t)length(p); size_t *b = vecsz(p, 0); detail_t d;
    if (b == NULL) { BAD_IN(); }
    size_t *o = (size_t *)R_alloc(n + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_inverse(b, n, o, n, &d);
    return result(st, &d, st == 0 ? out_vec(o, n) : R_NilValue);
}

SEXP rc_compose(SEXP p, SEXP q) {
    size_t n = (size_t)length(p); size_t m = (size_t)length(q);
    size_t *a = vecsz(p, 0); size_t *c = vecsz(q, 0); detail_t d;
    if (a == NULL || c == NULL) { BAD_IN(); }
    size_t *o = (size_t *)R_alloc(n + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_compose(a, n, c, m, o, n, &d);
    return result(st, &d, st == 0 ? out_vec(o, n) : R_NilValue);
}

SEXP rc_inversions(SEXP p) {
    size_t n = (size_t)length(p); size_t *b = vecsz(p, 0); uint64_t o = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    int32_t st = rm_combinatorics_inversions(b, n, &o, &d);
    return result(st, &d, st == 0 ? u64_string(o) : R_NilValue);
}

SEXP rc_is_even(SEXP p) {
    size_t n = (size_t)length(p); size_t *b = vecsz(p, 0); int32_t o = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    int32_t st = rm_combinatorics_is_even(b, n, &o, &d);
    return result(st, &d, st == 0 ? ScalarLogical(o) : R_NilValue);
}

SEXP rc_cycle_type(SEXP p) {
    size_t n = (size_t)length(p); size_t *b = vecsz(p, 0); size_t count = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    size_t *o = (size_t *)R_alloc(n + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_cycle_type(b, n, o, n, &count, &d);
    return result(st, &d, st == 0 ? out_vec(o, count) : R_NilValue);
}

SEXP rc_combination_rank(SEXP nn, SEXP items) {
    size_t n = 0; size_t k = (size_t)length(items); size_t *b = vecsz(items, 0); u128 o = {0, 0}; detail_t d;
    if (b == NULL || !to_size(nn, &n)) { BAD_IN(); }
    int32_t st = rm_combinatorics_combination_rank(n, b, k, &o, &d);
    return result(st, &d, st == 0 ? u128_string(o) : R_NilValue);
}

SEXP rc_combination_unrank(SEXP nn, SEXP rank, SEXP kk) {
    size_t n = 0; size_t k = 0; u128 r; detail_t d;
    if (!to_size(nn, &n) || !to_size(kk, &k) || !parse_u128(rank, &r)) { BAD_IN(); }
    size_t *o = (size_t *)R_alloc(k + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_combination_unrank(n, r, o, k, &d);
    return result(st, &d, st == 0 ? out_vec(o, k) : R_NilValue);
}

SEXP rc_gray(SEXP v, SEXP decode) {
    uint64_t x = 0; uint64_t o = 0; detail_t d;
    if (TYPEOF(v) != STRSXP || length(v) != 1) { BAD_IN(); }
    u128 t;
    if (!parse_u128(v, &t) || t.hi != 0) { BAD_IN(); }
    x = t.lo;
    int32_t st = asLogical(decode) ? rm_combinatorics_gray_decode(x, &o, &d)
                                   : rm_combinatorics_gray_encode(x, &o, &d);
    return result(st, &d, st == 0 ? u64_string(o) : R_NilValue);
}

SEXP rc_least_rotation(SEXP items) {
    size_t n = (size_t)length(items); uint64_t *b = vec64(items, 0); size_t o = 0; detail_t d;
    if (b == NULL) { BAD_IN(); }
    int32_t st = rm_combinatorics_least_rotation(b, n, &o, &d);
    return result(st, &d, st == 0 ? ScalarReal((double)o) : R_NilValue);
}

#define COUNT(NAME, FN) \
    SEXP NAME(SEXP nn, SEXP kk) { \
        size_t n = 0; size_t k = 0; u128 o = {0, 0}; detail_t d; \
        if (!to_size(nn, &n) || !to_size(kk, &k)) { BAD_IN(); } \
        int32_t st = FN(n, k, &o, &d); \
        return result(st, &d, st == 0 ? u128_string(o) : R_NilValue); \
    }
COUNT(rc_necklace_count, rm_combinatorics_necklace_count)
COUNT(rc_bracelet_count, rm_combinatorics_bracelet_count)

SEXP rc_prufer_encode(SEXP nn, SEXP edges) {
    size_t n = 0; size_t m = (size_t)length(edges); size_t *e = vecsz(edges, 0); detail_t d;
    if (e == NULL || !to_size(nn, &n)) { BAD_IN(); }
    size_t olen = n > 2 ? n - 2 : 0;
    size_t *w = (size_t *)R_alloc(n + 1, sizeof(size_t));
    size_t *o = (size_t *)R_alloc(olen + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_prufer_encode(n, e, m, w, n, o, olen, &d);
    return result(st, &d, st == 0 ? out_vec(o, olen) : R_NilValue);
}

SEXP rc_prufer_decode(SEXP code) {
    size_t m = (size_t)length(code); size_t *c = vecsz(code, 0); detail_t d;
    if (c == NULL) { BAD_IN(); }
    size_t *w = (size_t *)R_alloc(m + 3, sizeof(size_t));
    size_t olen = 2 * (m + 1);
    size_t *o = (size_t *)R_alloc(olen + 1, sizeof(size_t));
    int32_t st = rm_combinatorics_prufer_decode(c, m, w, m + 2, o, olen, &d);
    return result(st, &d, st == 0 ? out_vec(o, olen) : R_NilValue);
}

#define E(name, n) {#name, (DL_FUNC)&name, n}
static const R_CallMethodDef methods[] = {
    E(rc_permutation_rank, 1), E(rc_order, 1), E(rc_set_partition_rank, 1),
    E(rc_permutation_unrank, 2), E(rc_set_partition_unrank, 2),
    E(rc_next_permutation, 1), E(rc_next_set_partition, 1), E(rc_next_combination, 2),
    E(rc_next_necklace, 2), E(rc_next_integer_partition, 1), E(rc_inverse, 1),
    E(rc_compose, 2), E(rc_inversions, 1), E(rc_is_even, 1), E(rc_cycle_type, 1),
    E(rc_combination_rank, 2), E(rc_combination_unrank, 3), E(rc_gray, 2),
    E(rc_least_rotation, 1), E(rc_necklace_count, 2), E(rc_bracelet_count, 2),
    E(rc_prufer_encode, 2), E(rc_prufer_decode, 1), {NULL, NULL, 0}};

void R_init_ricemathcombinatorics(DllInfo *dll) {
    R_registerRoutines(dll, NULL, methods, NULL, NULL);
    R_useDynamicSymbols(dll, FALSE);
}
