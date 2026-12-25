      * Given the repository fixtures, when each function is called
      * through COBOL, then its result agrees with the fixture row.
      * Given input the C library rejects, when a function is called,
      * then the caller gets a status and the process goes on.
      * Run from the repository root. It reads the fixture file.
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REPLAY.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT FIXTURE ASSIGN TO "tests/fixtures/values.tsv"
               ORGANIZATION IS LINE SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD FIXTURE.
       01 LINE-TEXT PIC X(1024).
       WORKING-STORAGE SECTION.
       COPY "rm-status.cpy".
       COPY "rm-detail.cpy".
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==RES==.
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==RES2==.
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==TGT==.
       COPY "rm-u128.cpy" REPLACING ==:P:== BY ==ZERO128==.
       78 L-A VALUE 1.
       78 L-B VALUE 2.
       78 L-OUT VALUE 3.
       78 L-TGT VALUE 4.
       78 L-WORK VALUE 5.
       01 LISTS.
          05 LST OCCURS 5.
             10 LST-N BINARY-DOUBLE UNSIGNED.
             10 LST-V OCCURS 256 BINARY-DOUBLE UNSIGNED.
       01 TAB-CHAR PIC X VALUE X"09".
       01 F-NAME PIC X(40).
       01 F-ARGS PIC X(600).
       01 F-ERR PIC X(40).
       01 F-VAL PIC X(600).
       01 PART1 PIC X(600).
       01 PART2 PIC X(600).
       01 TOK PIC X(600).
       01 TOK2 PIC X(600).
       01 P-TEXT PIC X(600).
       01 P-IDX BINARY-LONG.
       01 PTR BINARY-LONG.
       01 TLEN BINARY-LONG.
       01 SP BINARY-LONG.
       01 SLEN BINARY-LONG.
       01 CPOS BINARY-LONG.
       01 DIGIT BINARY-LONG.
       01 LIMBS.
          05 LIMB OCCURS 4 BINARY-DOUBLE UNSIGNED.
       01 CARRY BINARY-DOUBLE UNSIGNED.
       01 TOTAL BINARY-DOUBLE UNSIGNED.
       01 RC BINARY-LONG.
       01 WANT BINARY-LONG.
       01 HAS BINARY-LONG.
       01 NN BINARY-DOUBLE UNSIGNED.
       01 KK BINARY-DOUBLE UNSIGNED.
       01 OL BINARY-DOUBLE UNSIGNED.
       01 EL BINARY-DOUBLE UNSIGNED.
       01 COUNT-OUT BINARY-DOUBLE UNSIGNED.
       01 NEWLEN BINARY-DOUBLE UNSIGNED.
       01 WORD1 BINARY-DOUBLE UNSIGNED.
       01 WORD2 BINARY-DOUBLE UNSIGNED.
       01 G-IN BINARY-DOUBLE UNSIGNED.
       01 ROWS-DONE BINARY-LONG VALUE 0.
       01 ROWS-SHOWN PIC Z(5)9.
       01 FOUND BINARY-LONG.
       01 I BINARY-LONG.
       01 J BINARY-LONG.
       01 DONE-FLAG BINARY-LONG.
       01 FAIL-TEXT PIC X(40).
       01 EOF-FLAG BINARY-LONG VALUE 0.
       01 K0 BINARY-DOUBLE UNSIGNED VALUE 0.
       01 K1 BINARY-DOUBLE UNSIGNED VALUE 1.
       01 K2 BINARY-DOUBLE UNSIGNED VALUE 2.
       01 K3 BINARY-DOUBLE UNSIGNED VALUE 3.
       01 K6 BINARY-DOUBLE UNSIGNED VALUE 6.
       01 K26 BINARY-DOUBLE UNSIGNED VALUE 26.
       01 K35 BINARY-DOUBLE UNSIGNED VALUE 35.
       01 K256 BINARY-DOUBLE UNSIGNED VALUE 256.
       01 NULLP USAGE POINTER.
       PROCEDURE DIVISION.
       MAIN-PARA.
           OPEN INPUT FIXTURE
           READ FIXTURE
           READ FIXTURE
           PERFORM UNTIL EOF-FLAG = 1
               READ FIXTURE
                   AT END MOVE 1 TO EOF-FLAG
                   NOT AT END PERFORM ROW-PARA
               END-READ
           END-PERFORM
           CLOSE FIXTURE
           PERFORM ERRORS-PARA
           MOVE ROWS-DONE TO ROWS-SHOWN
           DISPLAY "COBOL: " FUNCTION TRIM(ROWS-SHOWN)
               " fixture rows; all 24 functions and errors passed"
           STOP RUN.

       ROW-PARA.
           INITIALIZE LISTS
           MOVE SPACES TO F-NAME F-ARGS F-ERR F-VAL PART1 PART2
           UNSTRING LINE-TEXT DELIMITED BY TAB-CHAR
               INTO F-NAME F-ARGS F-ERR F-VAL
           END-UNSTRING
           IF F-ERR NOT = SPACES
               MOVE "unexpected error column" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF
           EVALUATE F-NAME
           WHEN "permutation_rank" PERFORM PERM-RANK-PARA
           WHEN "set_partition_rank" PERFORM SET-RANK-PARA
           WHEN "inverse" PERFORM INVERSE-PARA
           WHEN "inversions" PERFORM INVERSIONS-PARA
           WHEN "cycle_type" PERFORM CYCLE-PARA
           WHEN "order" PERFORM ORDER-PARA
           WHEN "compose" PERFORM COMPOSE-PARA
           WHEN "combination_rank" PERFORM COMB-RANK-PARA
           WHEN "gray_encode" PERFORM GRAY-PARA
           WHEN "necklace_count" PERFORM COUNT-PARA
           WHEN "bracelet_count" PERFORM COUNT-PARA
           WHEN "least_rotation" PERFORM ROTATION-PARA
           WHEN "prufer_encode" PERFORM PRUFER-PARA
           WHEN "next_permutation" PERFORM SEQUENCE-PARA
           WHEN "integer_partitions" PERFORM SEQUENCE-PARA
           WHEN "necklaces" PERFORM SEQUENCE-PARA
           WHEN OTHER
               MOVE "unhandled fixture function" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-EVALUATE
           ADD 1 TO ROWS-DONE.

       FAIL-PARA.
           DISPLAY "FAIL: " FAIL-TEXT " | " FUNCTION TRIM(F-NAME)
               " | " FUNCTION TRIM(F-ARGS)
           MOVE 1 TO RETURN-CODE
           STOP RUN.

       OK-PARA.
           IF RC NOT = RM-OK
               DISPLAY "status " RC
               MOVE "C call failed" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

      * Parse the comma list P-TEXT into list P-IDX.
       PARSE-LIST-PARA.
           MOVE 0 TO LST-N(P-IDX)
           IF P-TEXT NOT = SPACES
               MOVE 1 TO PTR
               COMPUTE TLEN =
                   FUNCTION LENGTH(FUNCTION TRIM(P-TEXT TRAILING))
               PERFORM UNTIL PTR > TLEN
                   MOVE SPACES TO TOK
                   UNSTRING P-TEXT(1:TLEN) DELIMITED BY ","
                       INTO TOK WITH POINTER PTR
                   END-UNSTRING
                   ADD 1 TO LST-N(P-IDX)
                   COMPUTE LST-V(P-IDX, LST-N(P-IDX)) =
                       FUNCTION NUMVAL(TOK)
               END-PERFORM
           END-IF.

      * Parse the decimal text P-TEXT into TGT (a 128-bit value).
       PARSE-U128-PARA.
           INITIALIZE LIMBS
           COMPUTE TLEN =
               FUNCTION LENGTH(FUNCTION TRIM(P-TEXT TRAILING))
           PERFORM VARYING CPOS FROM 1 BY 1 UNTIL CPOS > TLEN
               COMPUTE DIGIT = FUNCTION ORD(P-TEXT(CPOS:1))
                   - FUNCTION ORD("0")
               IF DIGIT < 0 OR DIGIT > 9
                   MOVE "decimal digit" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
               MOVE DIGIT TO CARRY
               PERFORM VARYING J FROM 1 BY 1 UNTIL J > 4
                   COMPUTE TOTAL = LIMB(J) * 10 + CARRY
                   DIVIDE TOTAL BY 4294967296 GIVING CARRY
                       REMAINDER LIMB(J)
               END-PERFORM
               IF CARRY NOT = 0
                   MOVE "fixture exceeds u128" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
           END-PERFORM
           COMPUTE TGT-LO = LIMB(1) + LIMB(2) * 4294967296
           COMPUTE TGT-HI = LIMB(3) + LIMB(4) * 4294967296.

      * Compare RES with the decimal text in P-TEXT.
       CHECK-U128-PARA.
           PERFORM PARSE-U128-PARA
           IF RES-LO NOT = TGT-LO OR RES-HI NOT = TGT-HI
               MOVE "u128 value" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

      * Compare list P-IDX with the comma list in P-TEXT.
       SAME-LIST-PARA.
           MOVE P-IDX TO I
           MOVE L-TGT TO P-IDX
           PERFORM PARSE-LIST-PARA
           IF LST-N(I) NOT = LST-N(L-TGT)
               MOVE "array length" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF
           PERFORM VARYING J FROM 1 BY 1 UNTIL J > LST-N(L-TGT)
               IF LST-V(I, J) NOT = LST-V(L-TGT, J)
                   MOVE "array value" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
           END-PERFORM.

      * Split F-ARGS at the semicolon into PART1 and PART2.
       SPLIT-PARA.
           MOVE SPACES TO PART1 PART2
           UNSTRING F-ARGS DELIMITED BY ";" INTO PART1 PART2
           END-UNSTRING.

       LOAD-A-PARA.
           MOVE F-ARGS TO P-TEXT
           MOVE L-A TO P-IDX
           PERFORM PARSE-LIST-PARA.

       PERM-RANK-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_permutation_rank"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM CHECK-U128-PARA
           MOVE LST-N(L-A) TO LST-N(L-OUT)
           CALL "rm_combinatorics_permutation_unrank"
               USING BY VALUE RES-LO RES-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-ARGS TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA.

       SET-RANK-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_set_partition_rank"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM CHECK-U128-PARA
           MOVE LST-N(L-A) TO LST-N(L-OUT)
           CALL "rm_combinatorics_set_partition_unrank"
               USING BY VALUE RES-LO RES-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-ARGS TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA
      *    The successor has the next rank.
           CALL "rm_combinatorics_next_set_partition"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           IF HAS = 1
               CALL "rm_combinatorics_set_partition_rank"
                   USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                         BY REFERENCE RES2 RM-DETAIL
                   RETURNING RC
               END-CALL
               PERFORM OK-PARA
               IF RES2-LO NOT = RES-LO + 1 OR RES2-HI NOT = RES-HI
                   MOVE "growth successor" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
           END-IF.

       INVERSE-PARA.
           PERFORM LOAD-A-PARA
           MOVE LST-N(L-A) TO LST-N(L-OUT)
           CALL "rm_combinatorics_inverse"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA.

       INVERSIONS-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_inversions"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE WORD1 RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM PARSE-U128-PARA
           IF WORD1 NOT = TGT-LO
               MOVE "inversions" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF
           CALL "rm_combinatorics_is_even"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           IF (HAS = 1 AND FUNCTION MOD(WORD1, 2) NOT = 0)
              OR (HAS = 0 AND FUNCTION MOD(WORD1, 2) = 0)
               MOVE "parity" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

       CYCLE-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_cycle_type"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE COUNT-OUT RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE COUNT-OUT TO LST-N(L-OUT)
           MOVE F-VAL TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA.

       ORDER-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_order"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM CHECK-U128-PARA.

       COMPOSE-PARA.
           PERFORM SPLIT-PARA
           MOVE PART1 TO P-TEXT
           MOVE L-A TO P-IDX
           PERFORM PARSE-LIST-PARA
           MOVE PART2 TO P-TEXT
           MOVE L-B TO P-IDX
           PERFORM PARSE-LIST-PARA
           MOVE LST-N(L-A) TO LST-N(L-OUT)
           CALL "rm_combinatorics_compose"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE LST-V(L-B, 1)
                     BY VALUE LST-N(L-B)
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA.

       COMB-RANK-PARA.
           PERFORM SPLIT-PARA
           COMPUTE NN = FUNCTION NUMVAL(PART1)
           MOVE PART2 TO P-TEXT
           MOVE L-A TO P-IDX
           PERFORM PARSE-LIST-PARA
           CALL "rm_combinatorics_combination_rank"
               USING BY VALUE NN
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM CHECK-U128-PARA
           MOVE LST-N(L-A) TO LST-N(L-OUT)
           CALL "rm_combinatorics_combination_unrank"
               USING BY VALUE NN RES-LO RES-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE PART2 TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA
           CALL "rm_combinatorics_next_combination"
               USING BY VALUE NN
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           IF HAS = 1
               CALL "rm_combinatorics_combination_rank"
                   USING BY VALUE NN
                         BY REFERENCE LST-V(L-A, 1)
                         BY VALUE LST-N(L-A)
                         BY REFERENCE RES2 RM-DETAIL
                   RETURNING RC
               END-CALL
               PERFORM OK-PARA
               IF RES2-LO NOT = RES-LO + 1 OR RES2-HI NOT = RES-HI
                   MOVE "subset successor" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
           END-IF.

       GRAY-PARA.
           MOVE F-ARGS TO P-TEXT
           PERFORM PARSE-U128-PARA
           MOVE TGT-LO TO G-IN
           CALL "rm_combinatorics_gray_encode"
               USING BY VALUE G-IN
                     BY REFERENCE WORD1 RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM PARSE-U128-PARA
           IF WORD1 NOT = TGT-LO
               MOVE "gray encode" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF
           CALL "rm_combinatorics_gray_decode"
               USING BY VALUE WORD1
                     BY REFERENCE WORD2 RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           IF WORD2 NOT = G-IN
               MOVE "gray decode" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

       COUNT-PARA.
           PERFORM SPLIT-PARA
           COMPUTE NN = FUNCTION NUMVAL(PART1)
           COMPUTE KK = FUNCTION NUMVAL(PART2)
           IF F-NAME = "necklace_count"
               CALL "rm_combinatorics_necklace_count"
                   USING BY VALUE NN KK
                         BY REFERENCE RES RM-DETAIL
                   RETURNING RC
               END-CALL
           ELSE
               CALL "rm_combinatorics_bracelet_count"
                   USING BY VALUE NN KK
                         BY REFERENCE RES RM-DETAIL
                   RETURNING RC
               END-CALL
           END-IF
           PERFORM OK-PARA
           MOVE F-VAL TO P-TEXT
           PERFORM CHECK-U128-PARA.

       ROTATION-PARA.
           PERFORM LOAD-A-PARA
           CALL "rm_combinatorics_least_rotation"
               USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                     BY REFERENCE WORD1 RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           COMPUTE WORD2 = FUNCTION NUMVAL(F-VAL)
           IF WORD1 NOT = WORD2
               MOVE "least rotation" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

       PRUFER-PARA.
           PERFORM SPLIT-PARA
           COMPUTE NN = FUNCTION NUMVAL(PART1)
           MOVE PART2 TO P-TEXT
           MOVE L-A TO P-IDX
           PERFORM PARSE-LIST-PARA
           IF NN > 2
               COMPUTE OL = NN - 2
           ELSE
               MOVE 0 TO OL
           END-IF
           COMPUTE EL = 2 * (NN - 1)
           CALL "rm_combinatorics_prufer_encode"
               USING BY VALUE NN
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE LST-N(L-A)
                     BY REFERENCE LST-V(L-WORK, 1)
                     BY VALUE NN
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE OL
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
           MOVE OL TO LST-N(L-OUT)
           MOVE F-VAL TO P-TEXT
           MOVE L-OUT TO P-IDX
           PERFORM SAME-LIST-PARA
           CALL "rm_combinatorics_prufer_decode"
               USING LST-V(L-OUT, 1) BY VALUE OL
                     BY REFERENCE LST-V(L-WORK, 1)
                     BY VALUE NN
                     BY REFERENCE LST-V(L-B, 1)
                     BY VALUE EL
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM OK-PARA
      *    Edge order and direction are not part of the tree.
           PERFORM VARYING I FROM 1 BY 2 UNTIL I > LST-N(L-A)
               MOVE 0 TO FOUND
               PERFORM VARYING J FROM 1 BY 2 UNTIL J > EL
                   IF (LST-V(L-A, I) = LST-V(L-B, J)
                       AND LST-V(L-A, I + 1) = LST-V(L-B, J + 1))
                      OR (LST-V(L-A, I) = LST-V(L-B, J + 1)
                       AND LST-V(L-A, I + 1) = LST-V(L-B, J))
                       MOVE 1 TO FOUND
                   END-IF
               END-PERFORM
               IF FOUND = 0
                   MOVE "decoded tree" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
           END-PERFORM.

      * The expected column lists every object, with a bar between.
       SEQUENCE-PARA.
           EVALUATE F-NAME
           WHEN "next_permutation"
               PERFORM LOAD-A-PARA
           WHEN "integer_partitions"
               COMPUTE NN = FUNCTION NUMVAL(F-ARGS)
               MOVE NN TO LST-V(L-A, 1)
               MOVE 1 TO LST-N(L-A)
           WHEN OTHER
               PERFORM SPLIT-PARA
               COMPUTE LST-N(L-A) = FUNCTION NUMVAL(PART1)
               COMPUTE KK = FUNCTION NUMVAL(PART2)
           END-EVALUATE
           MOVE 1 TO SP
           MOVE 0 TO DONE-FLAG
           COMPUTE SLEN = FUNCTION LENGTH(FUNCTION TRIM(F-VAL TRAILING))
           PERFORM UNTIL DONE-FLAG = 1
               MOVE SPACES TO TOK2
               UNSTRING F-VAL(1:SLEN) DELIMITED BY "|"
                   INTO TOK2 WITH POINTER SP
               END-UNSTRING
               MOVE TOK2 TO P-TEXT
               MOVE L-A TO P-IDX
               PERFORM SAME-LIST-PARA
               EVALUATE F-NAME
               WHEN "next_permutation"
                   CALL "rm_combinatorics_next_permutation"
                       USING LST-V(L-A, 1) BY VALUE LST-N(L-A)
                             BY REFERENCE HAS RM-DETAIL
                       RETURNING RC
                   END-CALL
               WHEN "integer_partitions"
                   CALL "rm_combinatorics_next_integer_partition"
                       USING LST-V(L-A, 1) BY VALUE NN LST-N(L-A)
                             BY REFERENCE NEWLEN HAS RM-DETAIL
                       RETURNING RC
                   END-CALL
                   IF HAS = 1
                       MOVE NEWLEN TO LST-N(L-A)
                   END-IF
               WHEN OTHER
                   CALL "rm_combinatorics_next_necklace"
                       USING BY VALUE KK
                             BY REFERENCE LST-V(L-A, 1)
                             BY VALUE LST-N(L-A)
                             BY REFERENCE HAS RM-DETAIL
                       RETURNING RC
                   END-CALL
               END-EVALUATE
               PERFORM OK-PARA
               IF (HAS = 1 AND SP > SLEN)
                  OR (HAS = 0 AND SP NOT > SLEN)
                   MOVE "sequence termination" TO FAIL-TEXT
                   PERFORM FAIL-PARA
               END-IF
               IF HAS = 0
                   MOVE 1 TO DONE-FLAG
               END-IF
           END-PERFORM.

      * Check that the last call returned the status in WANT and that
      * the detail holds the same status.
       EXPECT-PARA.
           IF RC NOT = WANT OR RM-DETAIL-KIND NOT = WANT
               DISPLAY "wanted " WANT " got " RC " detail "
                   RM-DETAIL-KIND
               MOVE "error status" TO FAIL-TEXT
               PERFORM FAIL-PARA
           END-IF.

       ERRORS-PARA.
           MOVE "error cases" TO F-NAME
           MOVE SPACES TO F-ARGS
           INITIALIZE LISTS
           MOVE RM-INVALID-INPUT TO WANT
           CALL "rm_combinatorics_permutation_rank"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_permutation_unrank"
               USING BY VALUE ZERO128-LO ZERO128-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K35
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_inverse"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K2
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_inversions"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE WORD1 RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_is_even"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_cycle_type"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K2
                     BY REFERENCE COUNT-OUT RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_order"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_combination_rank"
               USING BY VALUE K2
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE K2
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_combination_unrank"
               USING BY VALUE K1 ZERO128-LO ZERO128-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K2
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_next_combination"
               USING BY VALUE K2
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE K2
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_next_necklace"
               USING BY VALUE K0
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE K2
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
      *    Growth string 2 2 starts above zero.
           MOVE 2 TO LST-V(L-A, 1) LST-V(L-A, 2)
           CALL "rm_combinatorics_set_partition_rank"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_set_partition_unrank"
               USING BY VALUE ZERO128-LO ZERO128-HI
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K26
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_next_set_partition"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
      *    Length errors.
           MOVE RM-LENGTH TO WANT
           MOVE 0 TO LST-V(L-A, 1)
           MOVE 1 TO LST-V(L-A, 2)
           CALL "rm_combinatorics_compose"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE K1
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K2
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_next_integer_partition"
               USING LST-V(L-OUT, 1) BY VALUE K2 K3
                     BY REFERENCE NEWLEN HAS RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_prufer_encode"
               USING BY VALUE K3
                     BY REFERENCE LST-V(L-A, 1)
                     BY VALUE K2
                     BY REFERENCE LST-V(L-WORK, 1)
                     BY VALUE K3
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K1
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_prufer_decode"
               USING LST-V(L-A, 1) BY VALUE K2
                     BY REFERENCE LST-V(L-WORK, 1)
                     BY VALUE K0
                     BY REFERENCE LST-V(L-OUT, 1)
                     BY VALUE K6
                     BY REFERENCE RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
      *    Results that do not fit.
           MOVE RM-OVERFLOW TO WANT
           CALL "rm_combinatorics_necklace_count"
               USING BY VALUE K256 K256
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
           CALL "rm_combinatorics_bracelet_count"
               USING BY VALUE K256 K256
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA
      *    A null pointer.
           MOVE RM-NULL-POINTER TO WANT
           SET NULLP TO NULL
           CALL "rm_combinatorics_permutation_rank"
               USING BY VALUE NULLP K1
                     BY REFERENCE RES RM-DETAIL
               RETURNING RC
           END-CALL
           PERFORM EXPECT-PARA.
