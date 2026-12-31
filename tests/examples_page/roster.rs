{
    use ricemath_combinatorics::permutation::{next_permutation, unrank};

    // Four workers (0 to 3) take the night shift in turn. There are 24 orders.
    let mut order = [0; 4];
    unrank(10, &mut order).unwrap();
    println!("order number 10 (of 24): {order:?}");

    // The next order for the following week.
    next_permutation(&mut order);
    println!("the week after: {order:?}");
}
