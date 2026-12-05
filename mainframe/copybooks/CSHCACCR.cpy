      *================================================================*
      * CSHCACCR - INTEREST ACCRUAL KSDS WCx.CSH.ACCRUAL.KSDS LRECL 150*
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER ACCOUNT + TYPE (SW SWEEP CREDIT / MI MARGIN    *
      * DEBIT) + MONTH. A SEGMENT IS A RUN OF DAYS WITH ONE RATE AND  *
      * DAY BASIS: CA-SEG-BAL-DAYS = SUM(BALANCE X DAYS). A RATE OR   *
      * BASIS CHANGE CLOSES THE SEGMENT INTO CA-CLOSED-ACCR (6 DP).   *
      * CA-MTD-ACCR = CLOSED + ROUND6(SEG-BAL-DAYS X RATE / BASIS).   *
      * RULES: CSH-BR-012 (6 DP, ROUND ONCE AT MONTH END), CSH-BR-021 *
      *================================================================*
       01  CSH-ACCRUAL-REC.
           05  CA-KEY.
               10  CA-ACCOUNT-NO        PIC X(10).
               10  CA-TYPE              PIC X(2).
                   88  CA-SWEEP-CREDIT      VALUE 'SW'.
                   88  CA-MARGIN-DEBIT      VALUE 'MI'.
               10  CA-PERIOD            PIC 9(6).
           05  CA-STATUS                PIC X(1).
               88  CA-OPEN                  VALUE 'O'.
               88  CA-POSTED                VALUE 'P'.
           05  CA-FIRST-ACCR-DATE       PIC 9(8).
           05  CA-LAST-ACCR-DATE        PIC 9(8).
           05  CA-DAYS                  PIC 9(3).
           05  CA-CLOSED-ACCR           PIC S9(9)V9(6)  COMP-3.
           05  CA-SEG-RATE              PIC S9(3)V9(6)  COMP-3.
           05  CA-SEG-BASIS             PIC 9(3).
           05  CA-SEG-BAL-DAYS          PIC S9(15)V99   COMP-3.
           05  CA-MTD-ACCR              PIC S9(9)V9(6)  COMP-3.
           05  CA-LAST-BAL              PIC S9(13)V99   COMP-3.
           05  CA-POSTED-AMT            PIC S9(11)V99   COMP-3.
           05  CA-POST-DATE             PIC 9(8).
           05  CA-MOVE-ID               PIC X(16).
           05  CA-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(24).
