{
    use ricemath_combinatorics::permutation::next_permutation;

    // Start with the items in rising order. Equal items are allowed.
    let mut items = [1, 2, 3];
    let mut seen = 1;
    println!("{items:?}");
    while next_permutation(&mut items) {
        seen += 1;
        println!("{items:?}");
    }
    println!("{seen} orderings; the list is back at {items:?}");
}
