//! Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. `no_std`, no allocation, exact integers.
//!
//! The seed has `permutation::{rank, unrank, next_permutation}`. `PLAN.md` lists the functions that follow.
#![no_std]
#![forbid(unsafe_code)]

pub mod arithmetic;
pub mod combination;
mod error;
pub mod gray;
pub mod partition;
pub mod permutation;

pub use error::Error;

pub use arithmetic::{compose, cycle_type, inverse, inversions, is_even, order};
pub use combination::{combination_rank, combination_unrank, next_combination};
pub use gray::{gray_decode, gray_encode};

pub use partition::{
    next_integer_partition, next_set_partition, set_partition_rank, set_partition_unrank,
};
