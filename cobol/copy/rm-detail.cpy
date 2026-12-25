      * rm_combinatorics_detail: written only when a call fails.
      * NAME and REASON end with a zero byte (LOW-VALUE).
       01 RM-DETAIL.
          05 RM-DETAIL-KIND BINARY-LONG VALUE 0.
          05 RM-DETAIL-NAME PIC X(32) VALUE SPACES.
          05 RM-DETAIL-REASON PIC X(96) VALUE SPACES.
