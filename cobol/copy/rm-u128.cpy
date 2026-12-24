      * rm_combinatorics_u128: value = HI * 2**64 + LO. Use with
      * COPY "rm-u128.cpy" REPLACING ==:P:== BY ==MY-RANK==.
       01 :P:.
          05 :P:-LO BINARY-DOUBLE UNSIGNED VALUE 0.
          05 :P:-HI BINARY-DOUBLE UNSIGNED VALUE 0.
