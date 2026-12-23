/* The list of UDFs: RM_UDF(c_name, ID, shape, type_text, argument_names, help, arg1_help, arg2_help).
 * The C export is rm_combinatorics_<c_name>. The Excel name is COMBINATORICS.<ID>.
 * Type text: Q is an XLOPER12, the first letter is the result, $ is thread safe. */
RM_UDF(inverse, "INVERSE", unary_slice, "QQ$", "p",
       "Inverse of a permutation. Result: a row of 0-based positions.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL)
RM_UDF(compose, "COMPOSE", binary_slice, "QQQ$", "p,q",
       "Product of two permutations: result[i] = p[q[i]]. Result: a row of 0-based positions.",
       "First permutation of 0..n-1 (positions).", "Second permutation of the same length (positions).")
RM_UDF(inversions, "INVERSIONS", unary_u64, "QQ$", "p",
       "Number of inversions of a permutation (a count of pairs).",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL)
RM_UDF(is_even, "IS_EVEN", unary_i32, "QQ$", "p",
       "1 if a permutation is even, 0 if it is odd.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL)
