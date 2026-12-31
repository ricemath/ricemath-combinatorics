{
    use ricemath_combinatorics::{gray_decode, gray_encode};

    // 3 is 011 and 4 is 100 in binary: three bits change.
    // Their Gray codes differ in one bit only.
    let (a, b) = (gray_encode(3), gray_encode(4));
    println!("gray_encode(3) = {a:03b}, gray_encode(4) = {b:03b}");
    println!("gray_decode({b}) = {}", gray_decode(b));
}
