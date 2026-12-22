//! Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. `no_std`, no allocation, exact integers.
//!
//! The seed has `permutation::{rank, unrank, next_permutation}`. `PLAN.md` lists the functions that follow.
#![no_std]
#![forbid(unsafe_code)]

mod error;
pub mod permutation;

pub use error::Error;
