{
    use ricemath_combinatorics::combination::{combination_rank, combination_unrank};

    // A lottery ticket: 6 numbers from 49. The numbers start at 0, so ball 1 is 0.
    let ticket = [3, 11, 19, 27, 35, 48];
    let place = combination_rank(49, &ticket).unwrap();
    println!("ticket {ticket:?} is number {place} of 13983816 tickets");

    // Read the ticket back from its number.
    let mut back = [0; 6];
    combination_unrank(49, place, &mut back).unwrap();
    println!("number {place} is ticket {back:?}");
}
