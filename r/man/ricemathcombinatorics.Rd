\name{ricemathcombinatorics}
\alias{ricemathcombinatorics}
\alias{permutation_rank}
\alias{permutation_unrank}
\alias{next_permutation}
\alias{inverse}
\alias{compose}
\alias{inversions}
\alias{is_even}
\alias{cycle_type}
\alias{permutation_order}
\alias{combination_rank}
\alias{combination_unrank}
\alias{next_combination}
\alias{gray_encode}
\alias{gray_decode}
\alias{set_partition_rank}
\alias{set_partition_unrank}
\alias{next_set_partition}
\alias{next_integer_partition}
\alias{least_rotation}
\alias{next_necklace}
\alias{necklace_count}
\alias{bracelet_count}
\alias{prufer_encode}
\alias{prufer_decode}
\title{Exact combinatorial functions}
\description{
Rank, unrank and next for permutations, subsets and set partitions, Gray codes,
integer partitions, necklaces and Pruefer codes. Items count from 0.
A result that can be larger than 2^53 is a string of decimal digits.
A \code{next_} function gives \code{NULL} at the last object.
A bad input stops with an error of class \code{combinatorics_error}.
}
\usage{
permutation_rank(p)
permutation_unrank(rank, n)
next_permutation(items)
inverse(p)
compose(p, q)
inversions(p)
is_even(p)
cycle_type(p)
permutation_order(p)
combination_rank(n, items)
combination_unrank(n, rank, k)
next_combination(n, items)
gray_encode(value)
gray_decode(code)
set_partition_rank(growth)
set_partition_unrank(rank, n)
next_set_partition(growth)
next_integer_partition(parts)
least_rotation(items)
next_necklace(k, items)
necklace_count(n, k)
bracelet_count(n, k)
prufer_encode(n, edges)
prufer_decode(code)
}
\arguments{
\item{p, q, items, growth, parts, edges, code}{Numeric vectors of whole numbers. They are dimensionless.}
\item{n, k}{Whole numbers: a size or a number of symbols.}
\item{rank, value}{A whole number, or a string of digits for a big one.}
}
\value{A vector, a string of digits, a logical, or \code{NULL} at the end of a walk.}
\examples{
permutation_rank(c(2, 0, 3, 1))
}
