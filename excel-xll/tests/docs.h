#ifndef RM_XLL_TEST_DOCS_H
#define RM_XLL_TEST_DOCS_H

/* The check of docs/excel-xll.md. The harness includes this file.
 * It prints the example lines through the exported UDFs and compares them with the text block after the
 * marker line of the document. It also checks that the document names every registered Excel name. */

#define DOCS_PATH "docs/excel-xll.md"
#define DOCS_MARKER "<!-- expected output of the XLL harness example -->"
#define DOCS_MAX_LINES 8U
#define DOCS_LINE 160U
#define DOCS_FILE 65536U

static char g_docs_text[DOCS_FILE];

static void docs_format(const XLOPER12 *r, char *out, size_t cap)
{
    out[0] = '\0';
    if (r == NULL) {
        (void)snprintf(out, cap, "(null)");
    } else if (r->xltype == xltypeNum) {
        (void)snprintf(out, cap, "%.12g", r->val.num);
    } else if (r->xltype == xltypeErr) {
        (void)snprintf(out, cap, "%s", r->val.err == xlerrNum ? "#NUM!" : "#VALUE!");
    } else if (r->xltype == xltypeMulti) {
        size_t used = (size_t)snprintf(out, cap, "{");
        for (int32_t i = 0; i < r->val.array.columns && used < cap; i++) {
            used += (size_t)snprintf(out + used, cap - used, "%s%.12g", i == 0 ? "" : ",",
                                     r->val.array.lparray[i].val.num);
        }
        if (used < cap) {
            (void)snprintf(out + used, cap - used, "}");
        }
    } else {
        (void)snprintf(out, cap, "(other type)");
    }
}

/* Make the example lines: three UDFs of three modules and one #NUM! case. */
static size_t docs_example(HMODULE xll, char lines[][DOCS_LINE])
{
    XLOPER12 cells[MAX_CELLS];
    char text[64];
    const double perm[4] = {2.0, 0.0, 1.0, 3.0};
    const double last[3] = {2.0, 3.0, 4.0};
    XLOPER12 xp = make_row(cells, perm, 4);
    const XLOPER12 *r = ((Udf1)udf_ptr(xll, "xll_inverse"))(&xp);

    docs_format(r, text, sizeof text);
    (void)snprintf(lines[0], DOCS_LINE, "=COMBINATORICS.INVERSE({2,0,1,3}) -> %s", text);
    r = ((UdfB)udf_ptr(xll, "xll_gray_encode"))(6.0);
    docs_format(r, text, sizeof text);
    (void)snprintf(lines[1], DOCS_LINE, "=COMBINATORICS.GRAY_ENCODE(6) -> %s", text);
    r = ((UdfBB)udf_ptr(xll, "xll_necklace_count"))(4.0, 2.0);
    docs_format(r, text, sizeof text);
    (void)snprintf(lines[2], DOCS_LINE, "=COMBINATORICS.NECKLACE_COUNT(4,2) -> %s", text);
    xp = make_row(cells, last, 3);
    r = ((UdfBQ)udf_ptr(xll, "xll_next_combination"))(5.0, &xp);
    docs_format(r, text, sizeof text);
    (void)snprintf(lines[3], DOCS_LINE, "=COMBINATORICS.NEXT_COMBINATION(5,{2,3,4}) -> %s", text);
    return 4;
}

/* Read the lines of the text block that follows the marker. */
static size_t docs_expected(char lines[][DOCS_LINE])
{
    FILE *f = fopen(DOCS_PATH, "rb");
    size_t n = 0;
    char *p;
    if (f == NULL) {
        return 0;
    }
    n = fread(g_docs_text, 1, sizeof g_docs_text - 1U, f);
    g_docs_text[n] = '\0';
    (void)fclose(f);
    n = 0;
    p = strstr(g_docs_text, DOCS_MARKER);
    if (p == NULL) {
        return 0;
    }
    p = strstr(p, "```text\n");
    if (p == NULL) {
        return 0;
    }
    p += strlen("```text\n");
    while (*p != '\0' && strncmp(p, "```", 3) != 0 && n < DOCS_MAX_LINES) {
        size_t len = 0;
        while (p[len] != '\0' && p[len] != '\n') {
            if (len < DOCS_LINE - 1U) {
                lines[n][len] = p[len];
            }
            len++;
        }
        lines[n][(len < DOCS_LINE - 1U) ? len : DOCS_LINE - 1U] = '\0';
        n++;
        p += len;
        if (*p == '\n') {
            p++;
        }
    }
    return n;
}

static void docs_run(HMODULE xll)
{
    char got[DOCS_MAX_LINES][DOCS_LINE];
    char want[DOCS_MAX_LINES][DOCS_LINE];
    size_t ng = docs_example(xll, got);
    size_t nw = docs_expected(want);
    int same = (ng == nw);

    check(nw > 0, "docs/excel-xll.md has the example block after the marker");
    for (size_t i = 0; same && i < ng; i++) {
        if (strcmp(got[i], want[i]) != 0) {
            (void)printf("docs: line %llu differs\n  document: %s\n  XLL:      %s\n", (unsigned long long)(i + 1U), want[i], got[i]);
            same = 0;
        }
    }
    if (ng != nw && nw > 0) {
        (void)printf("docs: the document has %llu example lines, the XLL gives %llu\n", (unsigned long long)nw, (unsigned long long)ng);
    }
    check(same, "the example block of docs/excel-xll.md equals the XLL output");
    for (size_t i = 0; i < sizeof k_expect / sizeof k_expect[0]; i++) {
        int named = strstr(g_docs_text, k_expect[i].name) != NULL;
        if (!named) {
            (void)printf("docs: %s is not named in the document\n", k_expect[i].name);
        }
        check(named, "the document names every registered Excel name");
    }
}

#endif /* RM_XLL_TEST_DOCS_H */
