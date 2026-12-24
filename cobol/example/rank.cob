      * Rank of the permutation 2 0 1 through the C library.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RANK-EXAMPLE.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY "rm-status.cpy".
       COPY "rm-detail.cpy".
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==RANK==.
       01 P-TABLE.
          05 P OCCURS 3 BINARY-DOUBLE UNSIGNED.
       01 P-LEN BINARY-DOUBLE UNSIGNED VALUE 3.
       01 STATUS-CODE BINARY-LONG.
       01 SHOWN PIC Z(19)9.
       PROCEDURE DIVISION.
           MOVE 2 TO P(1)
           MOVE 0 TO P(2)
           MOVE 1 TO P(3)
           CALL "rm_combinatorics_permutation_rank"
               USING P-TABLE BY VALUE P-LEN
                     BY REFERENCE RANK RM-DETAIL
               RETURNING STATUS-CODE
           END-CALL
           IF STATUS-CODE = RM-OK
               MOVE RANK-LO TO SHOWN
               DISPLAY "rank = " FUNCTION TRIM(SHOWN)
           ELSE
               DISPLAY "error status = " STATUS-CODE
           END-IF
           STOP RUN.
