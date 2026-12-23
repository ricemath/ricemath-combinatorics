//! Combinatorial objects for Rust: rank, unrank and next for permutations, subsets and set partitions, Gray codes, integer partitions, necklaces and Pruefer codes. `no_std`, no allocation, exact integers.
//!
//! Use it to number, list and count small combinatorial objects. Each module holds one kind of object:
//!
//! - [`permutation`] and [`arithmetic`]: orderings of `0..n`, and their inverse, product, cycles and order.
//! - [`combination`]: subsets of `0..n` with `k` items.
//! - [`partition`]: ways to split a set, and ways to write a number as a sum.
//! - [`necklace`]: rings of symbols, with exact counts.
//! - [`gray`]: codes in which neighbours differ in one bit.
//! - [`tree`]: Pruefer codes of labelled trees.
//!
//! Most objects have three kinds of function: `rank` (object to number), `unrank` (number to object)
//! and `next` (object to the following object). Most functions report a bad input as an [`Error`].
#![no_std]
#![forbid(unsafe_code)]

pub mod arithmetic;
pub mod combination;
mod error;
pub mod gray;
pub mod necklace;
pub mod partition;
pub mod permutation;
pub mod tree;

pub use error::Error;

pub use arithmetic::{compose, cycle_type, inverse, inversions, is_even, order};
pub use combination::{combination_rank, combination_unrank, next_combination};
pub use gray::{gray_decode, gray_encode};

pub use partition::{
    next_integer_partition, next_set_partition, set_partition_rank, set_partition_unrank,
};

pub use necklace::{bracelet_count, least_rotation, necklace_count, next_necklace};
pub use tree::{prufer_decode, prufer_encode};
