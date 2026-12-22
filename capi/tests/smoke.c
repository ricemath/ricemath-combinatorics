/* Smoke test: calls each export and checks the result. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "ricemath_combinatorics.h"

static void check(int condition, const char *expression, int line) {
    if (!condition) {
        (void)fprintf(stderr, "smoke.c:%d: %s\n", line, expression);
        exit(EXIT_FAILURE);
    }
}

#define CHECK(cond) check((cond), #cond, __LINE__)
#define OK(call) CHECK((call) == RM_COMBINATORICS_OK)

static void permutations(void) {
    rm_combinatorics_u128 big = {0, 0};
    const size_t p[4] = {2, 0, 3, 1};
    size_t out[4] = {0};
    int32_t flag = 0;

    OK(rm_combinatorics_permutation_rank(p, 4, &big, NULL));
    CHECK(big.lo == 13 && big.hi == 0);
    OK(rm_combinatorics_permutation_unrank(big, out, 4, NULL));
    CHECK(memcmp(out, p, sizeof p) == 0);
    {
        uint64_t items[3] = {1, 2, 3};
        OK(rm_combinatorics_next_permutation(items, 3, &flag, NULL));
        CHECK(flag == 1 && items[1] == 3 && items[2] == 2);
    }
}

static void arithmetic(void) {
    rm_combinatorics_u128 big = {0, 0};
    const size_t p[4] = {2, 0, 3, 1};
    const size_t q[4] = {1, 0, 2, 3};
    size_t out[8] = {0};
    size_t count = 0;
    uint64_t u = 0;
    int32_t flag = 0;

    OK(rm_combinatorics_inverse(p, 4, out, 4, NULL));
    CHECK(out[0] == 1 && out[1] == 3 && out[2] == 0 && out[3] == 2);
    OK(rm_combinatorics_compose(p, 4, q, 4, out, 4, NULL));
    CHECK(out[0] == 0 && out[1] == 2 && out[2] == 3 && out[3] == 1);
    OK(rm_combinatorics_inversions(p, 4, &u, NULL));
    CHECK(u == 3);
    OK(rm_combinatorics_is_even(p, 4, &flag, NULL));
    CHECK(flag == 0);
    OK(rm_combinatorics_cycle_type(p, 4, out, 8, &count, NULL));
    CHECK(count == 1 && out[0] == 4);
    OK(rm_combinatorics_order(p, 4, &big, NULL));
    CHECK(big.lo == 4 && big.hi == 0);
}

static void combinations_and_gray(void) {
    rm_combinatorics_u128 big = {0, 0};
    uint64_t u = 0;
    int32_t flag = 0;

    {
        size_t out[2] = {0};
        size_t items[2] = {2, 3};
        OK(rm_combinatorics_combination_rank(4, items, 2, &big, NULL));
        CHECK(big.lo == 5);
        OK(rm_combinatorics_combination_unrank(4, big, out, 2, NULL));
        CHECK(out[0] == 2 && out[1] == 3);
        items[0] = 0;
        items[1] = 3;
        OK(rm_combinatorics_next_combination(4, items, 2, &flag, NULL));
        CHECK(flag == 1 && items[0] == 1 && items[1] == 2);
    }
    OK(rm_combinatorics_gray_encode(6, &u, NULL));
    CHECK(u == 5);
    OK(rm_combinatorics_gray_decode(5, &u, NULL));
    CHECK(u == 6);
}

static void partitions(void) {
    rm_combinatorics_u128 big = {0, 0};
    size_t at = 0;
    int32_t flag = 0;

    {
        size_t out[4] = {0};
        size_t g[4] = {0, 1, 0, 2};
        OK(rm_combinatorics_set_partition_rank(g, 4, &big, NULL));
        OK(rm_combinatorics_set_partition_unrank(big, out, 4, NULL));
        CHECK(memcmp(out, g, sizeof g) == 0);
        OK(rm_combinatorics_next_set_partition(g, 4, &flag, NULL));
        CHECK(flag == 1);
    }
    {
        size_t parts[6] = {3, 1, 1, 0, 0, 0};
        OK(rm_combinatorics_next_integer_partition(parts, 6, 3, &at, &flag, NULL));
        CHECK(flag == 1 && at == 3 && parts[0] == 2 && parts[1] == 2 && parts[2] == 1);
    }
}

static void necklaces_and_trees(void) {
    rm_combinatorics_u128 big = {0, 0};
    size_t work[4] = {0};
    size_t at = 0;
    int32_t flag = 0;

    {
        const uint64_t word[3] = {1, 0, 1};
        OK(rm_combinatorics_least_rotation(word, 3, &at, NULL));
        CHECK(at == 1);
    }
    {
        size_t neck[3] = {0, 0, 1};
        OK(rm_combinatorics_next_necklace(2, neck, 3, &flag, NULL));
        CHECK(flag == 1 && neck[0] == 0 && neck[1] == 1 && neck[2] == 1);
    }
    OK(rm_combinatorics_necklace_count(4, 2, &big, NULL));
    CHECK(big.lo == 6);
    OK(rm_combinatorics_bracelet_count(4, 2, &big, NULL));
    CHECK(big.lo == 6);
    {
        const size_t edges[6] = {0, 1, 1, 2, 1, 3};
        size_t code[2] = {0, 0};
        size_t back[6] = {0};
        OK(rm_combinatorics_prufer_encode(4, edges, 6, work, 4, code, 2, NULL));
        CHECK(code[0] == 1 && code[1] == 1);
        OK(rm_combinatorics_prufer_decode(code, 2, work, 4, back, 6, NULL));
        CHECK(back[0] == 0 && back[5] == 3);
    }
}

static void errors(void) {
    rm_combinatorics_u128 big = {0, 0};
    rm_combinatorics_detail d;
    const size_t p[4] = {2, 0, 3, 1};
    uint64_t u = 0;
    int32_t st;

    /* Errors: a null pointer and a bad input write no output and fill the detail. */
    memset(&d, 0, sizeof d);
    st = rm_combinatorics_inversions(NULL, 4, &u, &d);
    CHECK(st == RM_COMBINATORICS_NULL_POINTER && d.kind == st && strcmp(d.name, "p") == 0);
    u = 77;
    {
        size_t out[4] = {0};
        const size_t bad[3] = {0, 0, 1};
        st = rm_combinatorics_inversions(bad, 3, &u, &d);
        CHECK(st == RM_COMBINATORICS_INVALID_INPUT && u == 77 && strcmp(d.name, "p") == 0);
        st = rm_combinatorics_inverse(p, 4, out, 2, &d);
        CHECK(st == RM_COMBINATORICS_LENGTH && d.kind == st);
    }
    st = rm_combinatorics_necklace_count(200, 200, &big, &d);
    CHECK(st == RM_COMBINATORICS_OVERFLOW);
    st = rm_combinatorics_gray_encode(1, NULL, NULL);
    CHECK(st == RM_COMBINATORICS_NULL_POINTER);
}

int main(void) {
    permutations();
    arithmetic();
    combinations_and_gray();
    partitions();
    necklaces_and_trees();
    errors();
    return 0;
}
