      *================================================================*
      * CSHCJRNL - CASH JOURNAL REQUEST (CSH.IN.JOURNAL) LRECL 200     *
      *            WCFILHDR FRAMED; ONE RECORD = ONE ACCOUNT-TO-ACCOUNT*
      *            CASH JOURNAL (CSHB5400, CSH-BR-034)                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-JOURNAL-REQ.
           05  JR-REC-TYPE              PIC X(2).
           05  JR-REQUEST-ID            PIC X(16).
           05  JR-FROM-ACCT             PIC X(10).
           05  JR-TO-ACCT               PIC X(10).
           05  JR-AMOUNT                PIC S9(13)V99   COMP-3.
      *    IRA CODES: CN CONTRIBUTION (CURRENT TAX YEAR), CP PRIOR-YEAR
      *    CONTRIBUTION (UNTIL 15 APRIL), RO ROLLOVER IN, DN NORMAL
      *    DISTRIBUTION (AGE 60+), DE EARLY DISTRIBUTION, TR IRA->IRA
           05  JR-IRA-CODE              PIC X(2).
               88  JR-CONTRIB               VALUE 'CN' 'CP'.
               88  JR-IRA-IN                VALUE 'CN' 'CP' 'RO'.
               88  JR-IRA-OUT               VALUE 'DN' 'DE'.
           05  JR-TAX-YEAR              PIC 9(4).
           05  JR-LOA-REF               PIC X(20).
           05  JR-MAKER                 PIC X(8).
           05  JR-CHECKER               PIC X(8).
           05  JR-MEMO                  PIC X(40).
           05  FILLER                   PIC X(72).
