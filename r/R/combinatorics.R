# Wrappers of the C library. Big results (128-bit and 64-bit) are decimal strings.

#' @useDynLib ricemathcombinatorics, .registration = TRUE
NULL

.fail <- function(res) {
  kinds <- c("invalid_input", "length", "overflow", "null_pointer", "internal")
  kind <- kinds[res[[1]]]
  stop(structure(
    class = c(paste0("combinatorics_", kind), "combinatorics_error", "error", "condition"),
    list(message = paste0(res[[2]], ": ", res[[3]]), call = NULL,
         kind = kind, name = res[[2]], reason = res[[3]])
  ))
}

.ok <- function(res) {
  if (res[[1]] != 0L) .fail(res)
  res[[4]]
}

# A big number is a string of digits or a whole number below 2^53.
.big <- function(x) {
  if (is.character(x)) return(x)
  if (is.numeric(x) && length(x) == 1L && !is.na(x) && x >= 0 && x == floor(x) && x < 2^53) {
    return(format(x, scientific = FALSE))
  }
  x
}

.vec <- function(x) {
  if (is.null(x)) x <- numeric(0)
  if (!is.numeric(x) || anyNA(x)) x <- NaN
  as.numeric(x)
}

.int <- function(x) if (is.numeric(x) && length(x) == 1L) as.numeric(x) else NaN

permutation_rank <- function(p) .ok(.Call(rc_permutation_rank, .vec(p)))
permutation_unrank <- function(rank, n) .ok(.Call(rc_permutation_unrank, .big(rank), .int(n)))
next_permutation <- function(items) .ok(.Call(rc_next_permutation, .vec(items)))
inverse <- function(p) .ok(.Call(rc_inverse, .vec(p)))
compose <- function(p, q) .ok(.Call(rc_compose, .vec(p), .vec(q)))
inversions <- function(p) .ok(.Call(rc_inversions, .vec(p)))
is_even <- function(p) .ok(.Call(rc_is_even, .vec(p)))
cycle_type <- function(p) .ok(.Call(rc_cycle_type, .vec(p)))
permutation_order <- function(p) .ok(.Call(rc_order, .vec(p)))
combination_rank <- function(n, items) .ok(.Call(rc_combination_rank, .int(n), .vec(items)))
combination_unrank <- function(n, rank, k) {
  .ok(.Call(rc_combination_unrank, .int(n), .big(rank), .int(k)))
}
next_combination <- function(n, items) .ok(.Call(rc_next_combination, .int(n), .vec(items)))
gray_encode <- function(value) .ok(.Call(rc_gray, .big(value), FALSE))
gray_decode <- function(code) .ok(.Call(rc_gray, .big(code), TRUE))
set_partition_rank <- function(growth) .ok(.Call(rc_set_partition_rank, .vec(growth)))
set_partition_unrank <- function(rank, n) {
  .ok(.Call(rc_set_partition_unrank, .big(rank), .int(n)))
}
next_set_partition <- function(growth) .ok(.Call(rc_next_set_partition, .vec(growth)))
next_integer_partition <- function(parts) .ok(.Call(rc_next_integer_partition, .vec(parts)))
least_rotation <- function(items) .ok(.Call(rc_least_rotation, .vec(items)))
next_necklace <- function(k, items) .ok(.Call(rc_next_necklace, .int(k), .vec(items)))
necklace_count <- function(n, k) .ok(.Call(rc_necklace_count, .int(n), .int(k)))
bracelet_count <- function(n, k) .ok(.Call(rc_bracelet_count, .int(n), .int(k)))
prufer_encode <- function(n, edges) .ok(.Call(rc_prufer_encode, .int(n), .vec(edges)))
prufer_decode <- function(code) .ok(.Call(rc_prufer_decode, .vec(code)))
