/* The complete example of docs/c-api.md. */
#include <stdio.h>

#include "ricemath_combinatorics.h"

int main(void) {
    const size_t perm[4] = {2, 0, 3, 1};
    size_t inv[4] = {0, 0, 0, 0};
    rm_combinatorics_u128 rank = {0, 0};
    rm_combinatorics_u128 count = {0, 0};
    rm_combinatorics_detail detail;
    int32_t status;

    status = rm_combinatorics_permutation_rank(perm, 4, &rank, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("rank = %llu\n", (unsigned long long)rank.lo);

    status = rm_combinatorics_inverse(perm, 4, inv, 4, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("inverse = %zu %zu %zu %zu\n", inv[0], inv[1], inv[2], inv[3]);

    status = rm_combinatorics_necklace_count(6, 3, &count, NULL);
    if (status != RM_COMBINATORICS_OK) {
        return 1;
    }
    (void)printf("necklaces(6, 3) = %llu\n", (unsigned long long)count.lo);

    status = rm_combinatorics_inverse(perm, 4, inv, 2, &detail);
    (void)printf("status = %d, kind = %d, argument = %s, reason = %s\n", (int)status,
                 (int)detail.kind, detail.name, detail.reason);
    return 0;
}
