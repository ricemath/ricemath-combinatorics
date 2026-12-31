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
//!
//! For a system without the standard library, add this line to `Cargo.toml`:
//!
//! ```toml
//! ricemath-combinatorics = { version = "0.1.0", default-features = false }
//! ```
//!
//! The `_f32` forms take `f32`. The `_ratio` forms take integers and exact ratios ([`ExactNumber`]).
//!
//! The `std` feature is an empty compatibility feature; the crate always uses `no_std`.
#![no_std]
#![forbid(unsafe_code)]

pub mod arithmetic;
pub mod combination;
mod error;
pub mod gray;
pub mod necklace;
mod number;
pub mod partition;
pub mod permutation;
pub mod tree;

pub use error::Error;
pub use number::{ExactNumber, Fraction};

pub use arithmetic::{compose, cycle_type, inverse, inversions, is_even, order};
pub use combination::{combination_rank, combination_unrank, next_combination};
pub use gray::{gray_decode, gray_encode};

pub use partition::{
    next_integer_partition, next_set_partition, set_partition_rank, set_partition_unrank,
};

pub use necklace::{bracelet_count, least_rotation, necklace_count, next_necklace};
pub use tree::{prufer_decode, prufer_encode};
