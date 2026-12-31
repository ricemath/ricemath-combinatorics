#ifndef RM_XLL_TEST_REPLAY_H
#define RM_XLL_TEST_REPLAY_H

/* Replay of the results file through the UDFs of the XLL. The harness includes this file.
 * Each `R` line of a registered UDF is called through its GetProcAddress pointer: status 0 gives an
 * xltypeNum with the same bits (or a one-row xltypeMulti), a status of an error gives the mapped
 * xltypeErr. Lines of functions that are not registered are counted and printed, not failed.
 * Rows that a cell cannot hold are skipped by exact rules (see rp_skip_reason) and counted. */

#define RP_MAX_VALS 256U
#define RP_MAX_ARGS 4U
#define RP_MAX_LINE 65536U
#define RP_MAX_DIFFS 10
#define RP_FIELDS 8U
#define RP_EXACT 9007199254740992ULL /* 2^53 */

typedef void (*RpAny)(void); /* any function: the call site casts it to its real type */

typedef struct RpVal {
    int is_slice;
    size_t len;
    uint64_t v[RP_MAX_VALS];
} RpVal;

typedef struct RpSpec {
    const char *name;
    const char *kinds; /* Q is a range argument, B is a number argument */
    int extra;         /* 0 none, 1 length of the first slice, 2 prufer work and out sizes, 3 iteration */
} RpSpec;

enum { RP_SKIP_BIG, RP_SKIP_EMPTY, RP_SKIP_SHAPE, RP_SKIP_KINDS };

typedef struct RpCounts {
    unsigned long lines;
    unsigned long replayed;
    unsigned long unregistered;
    unsigned long skipped[RP_SKIP_KINDS];
    unsigned long failed;
    int shown;
} RpCounts;

static const RpSpec k_specs[] = {
    {"inverse", "Q", 0},       {"inversions", "Q", 0},     {"compose", "QQ", 0},
    {"cycle_type", "QB", 1},   {"order", "Q", 0},          {"combination_rank", "BQ", 0},
    {"gray_encode", "B", 0},   {"least_rotation", "Q", 0}, {"necklace_count", "BB", 0},
    {"bracelet_count", "BB", 0}, {"set_partition_rank", "Q", 0}, {"prufer_encode", "BQBB", 2},
    {"next_permutation", "Q", 3},  {"permutation_rank", "Q", 0},
};

static RpVal g_rp_args[RP_MAX_ARGS];
static RpVal g_rp_want[RP_MAX_VALS];
static XLOPER12 g_rp_cells[RP_MAX_ARGS][RP_MAX_VALS];
static char g_rp_line[RP_MAX_LINE];

/* One token: `i<digits>` or `n<digits>`. Returns 0 at the end of the text, 1 for a token, -1 for bad text.
 * A number of 2^53 or more sets *big. */
static int rp_token(const char **p, char *kind, uint64_t *num, int *big)
{
    const char *s = *p;
    char *end = NULL;
    size_t digits = 0;
    if (*s == ',') {
        s++;
    }
    if (*s == '\0') {
        return 0;
    }
    if ((*s != 'i' && *s != 'n') || s[1] < '0' || s[1] > '9') {
        return -1;
    }
    *kind = *s;
    while (s[1U + digits] >= '0' && s[1U + digits] <= '9') {
        digits++;
    }
    *big = (digits > 19U);
    *num = *big ? UINT64_MAX : strtoull(s + 1, &end, 10);
    if (*num >= RP_EXACT) {
        *big = 1;
    }
    *p = s + 1U + digits;
    return 1;
}

/* A list of values: scalars and slices. Returns 0, or 1 when a row must be skipped (RP_SKIP_*+1 in *why). */
static int rp_parse(const char *text, RpVal *vals, size_t max, size_t *count, int *why)
{
    char kind = 0;
    uint64_t num = 0;
    int big = 0;
    int t = 0;
    *count = 0;
    if (strcmp(text, "-") == 0) {
        return 0;
    }
    while ((t = rp_token(&text, &kind, &num, &big)) == 1) {
        if (*count >= max) {
            *why = RP_SKIP_SHAPE;
            return 1;
        }
        RpVal *val = &vals[*count];
        val->is_slice = (kind == 'n');
        val->len = 0;
        if (kind == 'i') {
            val->v[0] = num;
            val->len = 1;
        } else if (num > RP_MAX_VALS) {
            *why = RP_SKIP_SHAPE;
            return 1;
        } else {
            for (uint64_t i = 0; i < num; i++) {
                char k2 = 0;
                if (rp_token(&text, &k2, &val->v[i], &big) != 1 || k2 != 'i') {
                    *why = RP_SKIP_SHAPE;
                    return 1;
                }
                val->len++;
            }
        }
        if (big) {
            *why = RP_SKIP_BIG;
            return 1;
        }
        (*count)++;
    }
    if (t < 0) {
        *why = RP_SKIP_SHAPE;
        return 1;
    }
    return 0;
}

static XLOPER12 rp_row(XLOPER12 *cells, const RpVal *val)
{
    XLOPER12 x;
    memset(&x, 0, sizeof x);
    for (size_t i = 0; i < val->len; i++) {
        cells[i].xltype = xltypeNum;
        cells[i].val.num = (double)val->v[i];
    }
    x.xltype = xltypeMulti;
    x.val.array.lparray = cells;
    x.val.array.rows = 1;
    x.val.array.columns = (int32_t)val->len;
    return x;
}

/* Call a UDF through its pointer. The kinds text gives the C signature (Windows x64 passes a number
 * argument in another register than a pointer, so each shape has its own type). */
static XLOPER12 *rp_call(RpAny fn, const char *kinds, XLOPER12 *x, const double *d)
{
    if (strcmp(kinds, "Q") == 0) {
        return ((XLOPER12 * (*)(XLOPER12 *))fn)(&x[0]);
    }
    if (strcmp(kinds, "QQ") == 0) {
        return ((XLOPER12 * (*)(XLOPER12 *, XLOPER12 *))fn)(&x[0], &x[1]);
    }
    if (strcmp(kinds, "QB") == 0) {
        return ((XLOPER12 * (*)(XLOPER12 *, double))fn)(&x[0], d[1]);
    }
    if (strcmp(kinds, "BQ") == 0) {
        return ((XLOPER12 * (*)(double, XLOPER12 *))fn)(d[0], &x[1]);
    }
    if (strcmp(kinds, "B") == 0) {
        return ((XLOPER12 * (*)(double))fn)(d[0]);
    }
    if (strcmp(kinds, "BB") == 0) {
        return ((XLOPER12 * (*)(double, double))fn)(d[0], d[1]);
    }
    if (strcmp(kinds, "BQBB") == 0) {
        return ((XLOPER12 * (*)(double, XLOPER12 *, double, double))fn)(d[0], &x[1], d[2], d[3]);
    }
    return NULL;
}

static void rp_note(RpCounts *c, const char *name, const char *what)
{
    c->failed++;
    if (c->shown < RP_MAX_DIFFS) {
        c->shown++;
        (void)printf("replay difference: %s: %s\n", name, what);
    }
}

static int rp_matches(const XLOPER12 *r, const RpVal *want)
{
    if (want->is_slice) {
        if (r == NULL || r->xltype != xltypeMulti || r->val.array.rows != 1 ||
            (size_t)r->val.array.columns != want->len) {
            return 0;
        }
        for (size_t i = 0; i < want->len; i++) {
            if (!same_bits(r->val.array.lparray[i].val.num, (double)want->v[i])) {
                return 0;
            }
        }
        return 1;
    }
    return r != NULL && r->xltype == xltypeNum && same_bits(r->val.num, (double)want->v[0]);
}

/* Fill the arguments of one call from the parsed values. Returns 1 when a row must be skipped. */
static int rp_build(const RpSpec *spec, size_t nvals, XLOPER12 *x, double *d, int *why)
{
    size_t slots = strlen(spec->kinds);
    size_t pos = 0;
    for (size_t i = 0; i < nvals; i++) {
        if (pos >= slots || g_rp_args[i].len == 0U || g_rp_args[i].is_slice != (spec->kinds[pos] == 'Q')) {
            *why = (g_rp_args[i].len == 0U) ? RP_SKIP_EMPTY : RP_SKIP_SHAPE;
            return 1;
        }
        if (spec->kinds[pos] == 'Q') {
            x[pos] = rp_row(g_rp_cells[i], &g_rp_args[i]);
        } else {
            d[pos] = (double)g_rp_args[i].v[0];
        }
        pos++;
    }
    if (spec->extra == 1 && pos == 1U && nvals >= 1U) {
        d[1] = (double)g_rp_args[0].len;
        return 0;
    }
    if (spec->extra == 2 && pos == 2U && g_rp_args[0].v[0] > 2U) {
        d[2] = (double)g_rp_args[0].v[0];
        d[3] = (double)(g_rp_args[0].v[0] - 2U);
        return 0;
    }
    if (pos != slots) {
        *why = (spec->extra == 2) ? RP_SKIP_EMPTY : RP_SKIP_SHAPE;
        return 1;
    }
    return 0;
}

/* The next_permutation lines list every permutation: each one gives the next, the last gives #NUM!. */
static void rp_iterate(RpAny fn, const char *name, const char *want_text, RpCounts *c)
{
    size_t count = 0;
    int why = 0;
    int ok = 1;
    char kind = 0;
    uint64_t num = 0;
    int big = 0;
    if (rp_token(&want_text, &kind, &num, &big) != 1 || kind != 'n' || big != 0) {
        c->skipped[RP_SKIP_SHAPE]++;
        return;
    }
    if (rp_parse(want_text, g_rp_want, RP_MAX_VALS, &count, &why) != 0 || count < 1U) {
        c->skipped[(why == 0) ? RP_SKIP_SHAPE : why]++;
        return;
    }
    for (size_t i = 0; i < count; i++) {
        XLOPER12 x = rp_row(g_rp_cells[0], &g_rp_want[i]);
        const XLOPER12 *r = ((XLOPER12 * (*)(XLOPER12 *))fn)(&x);
        ok = ok && ((i + 1U < count) ? rp_matches(r, &g_rp_want[i + 1U]) : is_error(r, xlerrNum));
    }
    c->replayed++;
    if (!ok) {
        rp_note(c, name, "iteration of next_permutation");
    }
}

static void rp_line(HMODULE xll, char **f, RpCounts *c)
{
    char proc[MAX_NAME];
    const RpSpec *spec = NULL;
    size_t nvals = 0;
    size_t nwant = 0;
    int why = 0;
    int status = 0;
    XLOPER12 x[RP_MAX_ARGS];
    double d[RP_MAX_ARGS] = {0.0, 0.0, 0.0, 0.0};
    char *colon = strchr(f[3], ':');
    RpAny fn = NULL;

    c->lines++;
    if (colon != NULL) {
        *colon = '\0';
    }
    (void)snprintf(proc, sizeof proc, "xll_%s", f[3]);
    fn = (RpAny)GetProcAddress(xll, proc);
    for (size_t i = 0; i < sizeof k_specs / sizeof k_specs[0]; i++) {
        spec = (strcmp(k_specs[i].name, f[3]) == 0) ? &k_specs[i] : spec;
    }
    if (fn == NULL) {
        c->unregistered++;
        return;
    }
    if (spec == NULL) {
        c->skipped[RP_SKIP_SHAPE]++;
        return;
    }
    memset(x, 0, sizeof x);
    status = (int)strtol(f[6], NULL, 10);
    if (rp_parse(f[4], g_rp_args, RP_MAX_ARGS, &nvals, &why) != 0 || rp_build(spec, nvals, x, d, &why) != 0) {
        c->skipped[why]++;
        return;
    }
    if (spec->extra == 3) {
        rp_iterate(fn, f[3], f[5], c);
        return;
    }
    if (status != 0) {
        const int32_t code = (status == RM_COMBINATORICS_INVALID_INPUT || status == RM_COMBINATORICS_OVERFLOW)
                                 ? xlerrNum
                                 : xlerrValue;
        c->replayed++;
        if (!is_error(rp_call(fn, spec->kinds, x, d), code)) {
            rp_note(c, f[3], "the error differs");
        }
        return;
    }
    if (rp_parse(f[5], g_rp_want, 1, &nwant, &why) != 0 || nwant != 1U || g_rp_want[0].len == 0U) {
        c->skipped[(why == 0) ? RP_SKIP_EMPTY : why]++;
        return;
    }
    c->replayed++;
    if (!rp_matches(rp_call(fn, spec->kinds, x, d), &g_rp_want[0])) {
        rp_note(c, f[3], "the bits differ");
    }
}

/* Split a line at tabs into 8 fields. Returns 1 for an R line with 8 fields. */
static int rp_split(char *line, char **f)
{
    size_t n = 0;
    char *s = line;
    char *eol = strpbrk(line, "\r\n");
    if (eol != NULL) {
        *eol = 0;
    }
    if (line[0] != 'R' || line[1] != '\t') {
        return 0;
    }
    while (n < RP_FIELDS) {
        f[n++] = s;
        s = strchr(s, '\t');
        if (s == NULL) {
            break;
        }
        *s++ = '\0';
    }
    return n == RP_FIELDS;
}

/* Replay the results file. Returns the number of failures: a missing file counts as one. */
static int replay_run(HMODULE xll, const char *path)
{
    RpCounts c;
    char *f[RP_FIELDS];
    unsigned long not_r = 0;
    FILE *in = fopen(path, "r");

    memset(&c, 0, sizeof c);
    if (in == NULL) {
        (void)printf("FAIL: the results file %s is missing\n", path);
        return 1;
    }
    while (fgets(g_rp_line, (int)sizeof g_rp_line, in) != NULL) {
        if (rp_split(g_rp_line, f)) {
            rp_line(xll, f, &c);
        } else {
            not_r++;
        }
    }
    (void)fclose(in);
    if (c.lines == 0U) {
        (void)printf("NOTE: the results file has no R line; nothing to replay\n");
    }
    (void)printf("replay: %lu lines, %lu replayed, %lu of functions not registered, %lu skipped "
                 "(>=2^53 %lu, empty %lu, shape %lu), %lu differences, %lu other lines\n",
                 c.lines, c.replayed, c.unregistered,
                 c.skipped[RP_SKIP_BIG] + c.skipped[RP_SKIP_EMPTY] + c.skipped[RP_SKIP_SHAPE],
                 c.skipped[RP_SKIP_BIG], c.skipped[RP_SKIP_EMPTY], c.skipped[RP_SKIP_SHAPE], c.failed, not_r);
    return (c.failed == 0U) ? 0 : 1;
}

#endif /* RM_XLL_TEST_REPLAY_H */
