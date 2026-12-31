{
    use ricemath_combinatorics::combination::{combination_rank, combination_unrank};

    // Choose 2 items from the set 0..5. There are C(5, 2) = 10 subsets.
    let place = combination_rank(5, &[1, 3]).unwrap();
    println!("[1, 3] is number {place} of 10");

    let mut back = [0; 2];
    combination_unrank(5, place, &mut back).unwrap();
    println!("number {place} is {back:?}");
}
