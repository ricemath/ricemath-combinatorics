{
    use ricemath_combinatorics::{bracelet_count, necklace_count};

    // A ring of 6 beads in 2 colours. A necklace may turn; a bracelet may also flip over.
    println!("{} necklaces", necklace_count(6, 2).unwrap());
    println!("{} bracelets", bracelet_count(6, 2).unwrap());
}
