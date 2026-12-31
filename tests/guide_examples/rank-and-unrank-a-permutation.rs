{
    use ricemath_combinatorics::permutation::{rank, unrank};

    // Three items, labelled 0, 1 and 2. There are 3! = 6 orderings.
    let place = rank(&[2, 0, 1]).unwrap();
    println!("[2, 0, 1] is number {place} of 6");

    // Build the ordering back from its number.
    let mut back = [0; 3];
    unrank(place, &mut back).unwrap();
    println!("number {place} is {back:?}");
}
