Read the plan and source rules before implementation.
Check the necklace and tree code against the work packet.
Start missing behavior with a failing Rust test.
Run focused tests and the repository gate. Keep fixtures unchanged.
The first focused run failed on the missing public functions. Added necklace code; counts retain quotient and remainder to avoid false overflow.
Added tree validation and both Pruefer directions. The next focused run exposed a denied trivial cast in a test; changed it to function-pointer coercion.
All six focused tests pass in under a second. The gate found two tests above the complexity limit; split them without adding lint exceptions.
