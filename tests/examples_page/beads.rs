{
    use ricemath_combinatorics::{bracelet_count, necklace_count};

    // A ring of 6 beads in 3 colours. A necklace may turn; a bracelet may also flip over.
    let necklaces = necklace_count(6, 3).unwrap();
    let bracelets = bracelet_count(6, 3).unwrap();
    println!("{necklaces} necklaces of 6 beads in 3 colours");
    println!("{bracelets} bracelets of 6 beads in 3 colours");
}
