/* The list of UDFs: RM_UDF(c_name, ID, shape, type_text, argument_names, help, arg1_help .. arg4_help; NULL when unused).
 * The C export is rm_combinatorics_<c_name>. The Excel name is COMBINATORICS.<ID>.
 * Type text: Q is an XLOPER12, the first letter is the result, $ is thread safe. */
RM_UDF(inverse, "INVERSE", unary_slice, "QQ$", "p",
       "Inverse of a permutation. Result: a row of 0-based positions.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL, NULL, NULL)
RM_UDF(compose, "COMPOSE", binary_slice, "QQQ$", "p,q",
       "Product of two permutations: result[i] = p[q[i]]. Result: a row of 0-based positions.",
       "First permutation of 0..n-1 (positions).", "Second permutation of the same length (positions).", NULL, NULL)
RM_UDF(inversions, "INVERSIONS", unary_u64, "QQ$", "p",
       "Number of inversions of a permutation (a count of pairs).",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL, NULL, NULL)
RM_UDF(is_even, "IS_EVEN", unary_i32, "QQ$", "p",
       "1 if a permutation is even, 0 if it is odd.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL, NULL, NULL)
RM_UDF(cycle_type, "CYCLE_TYPE", slice_count_row, "QQB$", "p,out",
       "Cycle lengths of a permutation, largest first. Result: a row of counts.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", "Size of the output buffer (a count of cells).", NULL, NULL)
RM_UDF(order, "ORDER", slice_u128, "QQ$", "p",
       "Order of a permutation (a count). #NUM! when it is 2^53 or more.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL, NULL, NULL)
RM_UDF(combination_rank, "COMBINATION_RANK", n_slice_u128, "QBQ$", "n,items",
       "Rank of a k-subset of 0..n-1 (a count).",
       "Size of the ground set (a count).", "The subset as a row of increasing whole numbers (items).", NULL, NULL)
RM_UDF(combination_unrank, "COMBINATION_UNRANK", n_rank_row, "QBBB$", "n,rank,out",
       "The k-subset of 0..n-1 with a given rank. Result: a row of items.",
       "Size of the ground set (a count).", "Rank of the subset (a count).", "Size k of the subset (a count).", NULL)
RM_UDF(next_combination, "NEXT_COMBINATION", n_slice_next, "QBQ$", "n,items",
       "Next k-subset in lexicographic order. #NUM! after the last one.",
       "Size of the ground set (a count).", "The subset as a row of increasing whole numbers (items).", NULL, NULL)
RM_UDF(gray_encode, "GRAY_ENCODE", u64_u64, "QB$", "value",
       "Binary Gray code of a whole number.",
       "Whole number below 2^53 (a value).", NULL, NULL, NULL)
RM_UDF(gray_decode, "GRAY_DECODE", u64_u64, "QB$", "code",
       "Whole number of a binary Gray code.",
       "Gray code, a whole number below 2^53 (a code).", NULL, NULL, NULL)
RM_UDF(least_rotation, "LEAST_ROTATION", slice_index, "QQ$", "items",
       "Start of the least rotation of a row (a 0-based position).",
       "Row of whole numbers (items).", NULL, NULL, NULL)
RM_UDF(next_necklace, "NEXT_NECKLACE", n_slice_next, "QBQ$", "k,items",
       "Next necklace over k symbols. #NUM! after the last one.",
       "Number of symbols (a count).", "The necklace as a row of whole numbers below k (symbols).", NULL, NULL)
RM_UDF(necklace_count, "NECKLACE_COUNT", nk_u128, "QBB$", "n,k",
       "Number of necklaces of length n over k symbols (a count).",
       "Length (a count).", "Number of symbols (a count).", NULL, NULL)
RM_UDF(bracelet_count, "BRACELET_COUNT", nk_u128, "QBB$", "n,k",
       "Number of bracelets of length n over k symbols (a count).",
       "Length (a count).", "Number of symbols (a count).", NULL, NULL)
RM_UDF(set_partition_rank, "SET_PARTITION_RANK", slice_u128, "QQ$", "growth",
       "Rank of a set partition (a count).",
       "Restricted growth string as a row or column of whole numbers (block numbers).", NULL, NULL, NULL)
RM_UDF(set_partition_unrank, "SET_PARTITION_UNRANK", rank_row, "QBB$", "rank,out",
       "Set partition with a given rank. Result: a row of block numbers.",
       "Rank of the set partition (a count).", "Number of items (a count).", NULL, NULL)
RM_UDF(next_set_partition, "NEXT_SET_PARTITION", next_size, "QQ$", "growth",
       "Next restricted growth string. #NUM! after the last one.",
       "Restricted growth string as a row or column of whole numbers (block numbers).", NULL, NULL, NULL)
RM_UDF(next_integer_partition, "NEXT_INTEGER_PARTITION", next_int_part, "QQB$", "parts,len",
       "Next integer partition. Result: a row of parts.",
       "Parts as a row of whole numbers, largest first.", "Number of parts in use (a count).", NULL, NULL)
RM_UDF(next_permutation, "NEXT_PERMUTATION", next_u64, "QQ$", "items",
       "Next permutation in lexicographic order. #NUM! after the last one.",
       "Row of whole numbers (items).", NULL, NULL, NULL)
RM_UDF(permutation_rank, "PERMUTATION_RANK", slice_u128, "QQ$", "p",
       "Rank of a permutation of 0..n-1 (a count). #NUM! when it is not a permutation or the rank is 2^53 or more.",
       "Permutation of 0..n-1 as a row or column of whole numbers (positions).", NULL, NULL, NULL)
RM_UDF(permutation_unrank, "PERMUTATION_UNRANK", rank_row, "QBB$", "rank,out",
       "Permutation of 0..out-1 with a given rank. Result: a row of positions. #NUM! when the rank is too big.",
       "Rank of the permutation (a count).", "Number of items (a count).", NULL, NULL)
RM_UDF(prufer_encode, "PRUFER_ENCODE", prufer_enc, "QBQBB$", "n,edges,work,out",
       "Pruefer code of a tree. Result: a row of vertex numbers.",
       "Number of vertices (a count).", "Edges as a row: 2 (n - 1) vertex numbers.",
       "Size of the work buffer, at least n (a count).", "Size of the output, at least n - 2 (a count).")
RM_UDF(prufer_decode, "PRUFER_DECODE", prufer_dec, "QQBB$", "code,work,out",
       "Edges of the tree of a Pruefer code. Result: a row of vertex numbers.",
       "Pruefer code as a row of vertex numbers.", "Size of the work buffer, at least length + 2 (a count).",
       "Size of the output, at least 2 (length + 1) (a count).", NULL)
