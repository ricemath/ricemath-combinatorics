# Examples

**Languages:** [Rust](https://github.com/ricemath/ricemath-combinatorics/blob/main/README.md) | [Go](https://github.com/ricemath/ricemath-combinatorics/blob/main/go/README.md) | [Python](https://github.com/ricemath/ricemath-combinatorics/blob/main/python/README.md) | [JavaScript and TypeScript](https://github.com/ricemath/ricemath-combinatorics/blob/main/wasm/js/README.md) | [C](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/c-api.md) | [R](https://github.com/ricemath/ricemath-combinatorics/blob/main/r/README.md) | [Perl](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/perl.md) | [Java](https://github.com/ricemath/ricemath-combinatorics/blob/main/java/README.md) | [Ada](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/ada.md) | [Kotlin](https://github.com/ricemath/ricemath-combinatorics/blob/main/kotlin/README.md) | [Fortran](https://github.com/ricemath/ricemath-combinatorics/blob/main/fortran/README.md) | [COBOL](https://github.com/ricemath/ricemath-combinatorics/blob/main/cobol/README.md) | [MATLAB and Octave](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/matlab.md) | [C# and .NET](https://github.com/ricemath/ricemath-combinatorics/blob/main/csharp/README.md) | [Excel](https://github.com/ricemath/ricemath-combinatorics/blob/main/docs/excel.md) | [PHP](https://github.com/ricemath/ricemath-combinatorics/blob/main/php/README.md) | [Swift](https://github.com/ricemath/ricemath-combinatorics/blob/main/swift/README.md) | [Visual Basic](https://github.com/ricemath/ricemath-combinatorics/blob/main/vb/README.md) | [Blood](https://github.com/ricemath/ricemath-combinatorics/blob/main/blood/README.md)

The gate runs each example and compares the output with the text on this page.

## Number a lottery ticket

```rust
use ricemath_combinatorics::combination::{combination_rank, combination_unrank};

// A lottery ticket: 6 numbers from 49. The numbers start at 0, so ball 1 is 0.
let ticket = [3, 11, 19, 27, 35, 48];
let place = combination_rank(49, &ticket).unwrap();
println!("ticket {ticket:?} is number {place} of 13983816 tickets");

// Read the ticket back from its number.
let mut back = [0; 6];
combination_unrank(49, place, &mut back).unwrap();
println!("number {place} is ticket {back:?}");
```

```text
ticket [3, 11, 19, 27, 35, 48] is number 5377699 of 13983816 tickets
number 5377699 is ticket [3, 11, 19, 27, 35, 48]
```

## Plan a night-shift roster

```rust
use ricemath_combinatorics::permutation::{next_permutation, unrank};

// Four workers (0 to 3) take the night shift in turn. There are 24 orders.
let mut order = [0; 4];
unrank(10, &mut order).unwrap();
println!("order number 10 (of 24): {order:?}");

// The next order for the following week.
next_permutation(&mut order);
println!("the week after: {order:?}");
```

```text
order number 10 (of 24): [1, 3, 0, 2]
the week after: [1, 3, 2, 0]
```

## Count rings of beads

```rust
use ricemath_combinatorics::{bracelet_count, necklace_count};

// A ring of 6 beads in 3 colours. A necklace may turn; a bracelet may also flip over.
let necklaces = necklace_count(6, 3).unwrap();
let bracelets = bracelet_count(6, 3).unwrap();
println!("{necklaces} necklaces of 6 beads in 3 colours");
println!("{bracelets} bracelets of 6 beads in 3 colours");
```

```text
130 necklaces of 6 beads in 3 colours
92 bracelets of 6 beads in 3 colours
```

---
**[justanyone.com](https://justanyone.com)** is the home page of Kevin J. Rice, who makes this library.

Copyright (c) 2026 Kevin J. Rice. Licensed under the [MIT licence](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-MIT) or the [Apache Licence 2.0](https://github.com/ricemath/ricemath-combinatorics/blob/main/LICENSE-APACHE), at your option.

<!-- user-page -->
