# Replay tests/fixtures/values.tsv (made by the generator) and test the error contract.
root <- normalizePath(file.path(testthat::test_path(), "..", "..", ".."), mustWork = FALSE)
fixture <- Sys.getenv("RM_FIXTURES", file.path(root, "tests", "fixtures", "values.tsv"))

nums <- function(s) if (s == "") numeric(0) else as.numeric(strsplit(s, ",", fixed = TRUE)[[1]])
text <- function(v) paste(format(v, scientific = FALSE, trim = TRUE), collapse = ",")
walk <- function(start, step) {
  out <- list(start); cur <- start
  while (!is.null(nxt <- step(cur))) { out[[length(out) + 1L]] <- nxt; cur <- nxt }
  paste(vapply(out, text, ""), collapse = "|")
}
norm_edges <- function(e) {
  m <- matrix(e, ncol = 2, byrow = TRUE)
  m <- t(apply(m, 1, sort))
  m[order(m[, 1], m[, 2]), , drop = FALSE]
}

replay <- function(fn, args, value) {
  if (fn == "permutation_rank") {
    expect_equal(text(permutation_unrank(value, length(nums(args)))), text(nums(args)))
    return(permutation_rank(nums(args)))
  }
  if (fn == "set_partition_rank") {
    expect_equal(text(set_partition_unrank(value, length(nums(args)))), text(nums(args)))
    return(set_partition_rank(nums(args)))
  }
  if (fn == "combination_rank") {
    a <- strsplit(args, ";", fixed = TRUE)[[1]]; n <- as.numeric(a[1])
    items <- nums(if (length(a) > 1) a[2] else "")
    expect_equal(text(combination_unrank(n, value, length(items))), text(items))
    return(combination_rank(n, items))
  }
  if (fn == "compose") {
    a <- strsplit(args, ";", fixed = TRUE)[[1]]
    return(text(compose(nums(a[1]), nums(a[2]))))
  }
  if (fn == "gray_encode") {
    r <- gray_encode(args); expect_equal(gray_decode(r), args); return(r)
  }
  if (fn == "necklace_count") return(do.call(necklace_count, as.list(as.numeric(strsplit(args, ";")[[1]]))))
  if (fn == "bracelet_count") return(do.call(bracelet_count, as.list(as.numeric(strsplit(args, ";")[[1]]))))
  if (fn == "next_permutation") return(walk(sort(nums(args)), next_permutation))
  if (fn == "integer_partitions") return(walk(as.numeric(args), next_integer_partition))
  if (fn == "necklaces") {
    a <- as.numeric(strsplit(args, ";", fixed = TRUE)[[1]])
    return(walk(rep(0, a[1]), function(x) next_necklace(a[2], x)))
  }
  if (fn == "prufer_encode") {
    a <- strsplit(args, ";", fixed = TRUE)[[1]]; n <- as.numeric(a[1]); e <- nums(a[2])
    code <- prufer_encode(n, e)
    expect_equal(norm_edges(prufer_decode(code)), norm_edges(e))
    return(text(code))
  }
  r <- get(if (fn == "order") "permutation_order" else fn)(nums(args))
  if (is.numeric(r)) text(r) else as.character(r)
}

test_that("every function agrees with the generated fixtures", {
  skip_if_not(file.exists(fixture), "fixture file not found")
  rows <- readLines(fixture)
  rows <- rows[-(1:2)]
  checked <- 0L
  for (line in rows) {
    f <- strsplit(line, "\t", fixed = TRUE)[[1]]
    f <- c(f, rep("", 5 - length(f)))
    expect_equal(replay(f[1], f[2], f[4]), f[4], info = paste(f[1], f[2]))
    checked <- checked + 1L
  }
  expect_gt(checked, 1000L)
})

test_that("all functions of the header are exported", {
  fns <- c("permutation_rank", "permutation_unrank", "next_permutation", "inverse", "compose",
           "inversions", "is_even", "cycle_type", "permutation_order", "combination_rank",
           "combination_unrank", "next_combination", "gray_encode", "gray_decode",
           "set_partition_rank", "set_partition_unrank", "next_set_partition",
           "next_integer_partition", "least_rotation", "next_necklace", "necklace_count",
           "bracelet_count", "prufer_encode", "prufer_decode")
  for (f in fns) expect_true(is.function(get(f)), info = f)
  expect_true(is_even(c(0, 1, 2)))
  expect_false(is_even(c(1, 0, 2)))
  expect_null(next_permutation(c(2, 1, 0)))
})

test_that("input the C library rejects gives an R error and the process goes on", {
  expect_error(permutation_rank(c(0, 0, 1)), class = "combinatorics_invalid_input")
  expect_error(combination_rank(3, c(2, 1)), class = "combinatorics_invalid_input")
  expect_error(set_partition_rank(c(0, 2)), class = "combinatorics_invalid_input")
  expect_error(compose(c(0, 1), 0), class = "combinatorics_length")
  expect_error(necklace_count(256, 2), class = "combinatorics_overflow")
  expect_error(permutation_rank(c(1.5)), class = "combinatorics_invalid_input")
  expect_error(permutation_rank(-1), class = "combinatorics_invalid_input")
  expect_error(permutation_rank(NA_real_), class = "combinatorics_invalid_input")
  expect_error(gray_encode("18446744073709551616"), class = "combinatorics_invalid_input")
  expect_error(permutation_unrank("abc", 3), class = "combinatorics_invalid_input")
  expect_error(permutation_unrank(99, 3), class = "combinatorics_error")
  err <- tryCatch(compose(c(0, 1), 0), error = function(e) e)
  expect_equal(err$name, "q")
  expect_equal(permutation_rank(c(2, 0, 3, 1)), "13")
})

test_that("wide values stay exact", {
  expect_equal(gray_decode(gray_encode("18446744073709551615")), "18446744073709551615")
  expect_gt(nchar(permutation_rank(rev(0:29))), 19L)
})
