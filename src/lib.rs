//! Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. `no_std`, no allocation, exact integers.
//!
//! The seed has `permutation::{rank, unrank, next_permutation}`. `PLAN.md` lists the functions that follow.
#![no_std]
#![forbid(unsafe_code)]

pub mod arithmetic;
mod error;
pub mod permutation;

pub use error::Error;

pub use arithmetic::{compose, cycle_type, inverse, inversions, is_even, order};
