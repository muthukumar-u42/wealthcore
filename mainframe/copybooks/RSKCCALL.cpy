      *================================================================*
      * RSKCCALL - MARGIN CALL (RSK_CALL)                              *
      *            WCx.RSK.CALLS.KSDS LRECL 200, KEY MC-KEY (20)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ROW PER CALL: ACCOUNT, ISSUE DATE, SEQUENCE OF THE DAY (02 *
      * = ADDITIONAL CALL WHEN THE DEFICIENCY GREW). TYPE HS = HOUSE / *
      * MAINTENANCE (RSK-BR-021). STATUS OPEN -> MET (CASH DEPOSIT OR  *
      * MARKET RECOVERY BEFORE THE DUE DATE, RSK-BR-022) OR LIQ (UNMET *
      * PAST THE DUE DATE: LIQUIDATION REQUIRED, RSK-BR-023).          *
      * MC-SELL-AMT = OPEN AMOUNT / EFFECTIVE HOUSE RATE AT ISSUE.     *
      *================================================================*
       01  RSK-CALL-REC.
           05  MC-KEY.
               10  MC-ACCOUNT-NO        PIC X(10).
               10  MC-ISSUE-DATE        PIC 9(8).
               10  MC-SEQ               PIC 9(2).
           05  MC-TYPE                  PIC X(2).
               88  MC-HOUSE                 VALUE 'HS'.
           05  MC-STATUS                PIC X(4).
               88  MC-OPEN                  VALUE 'OPEN'.
               88  MC-MET                   VALUE 'MET '.
               88  MC-LIQ                   VALUE 'LIQ '.
               88  MC-UNMET                 VALUE 'OPEN' 'LIQ '.
           05  MC-ORIG-AMT              PIC S9(13)V99   COMP-3.
           05  MC-OPEN-AMT              PIC S9(13)V99   COMP-3.
           05  MC-SELL-AMT              PIC S9(13)V99   COMP-3.
           05  MC-DUE-DATE              PIC 9(8).
           05  MC-LIQ-ALLOWED           PIC X(1).
           05  MC-MET-DATE              PIC 9(8).
           05  MC-MET-BY                PIC X(4).
           05  MC-AGE-DAYS              PIC 9(3).
           05  MC-LAST-DEFIC            PIC S9(13)V99   COMP-3.
           05  MC-LAST-EVAL-DATE        PIC 9(8).
           05  MC-EQUITY-PCT            PIC S9(5)V99    COMP-3.
           05  MC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(90).
