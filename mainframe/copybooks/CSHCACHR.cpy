      *================================================================*
      * CSHCACHR - ACH REQUEST / RETURN (CSH.IN.ACH) LRECL 200         *
      *            WCFILHDR FRAMED. AH = ENTRY, AR = RDFI RETURN       *
      *            (CSHB5200, CSH-BR-033)                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  CSH-ACH-REQ.
           05  AH-REC-TYPE              PIC X(2).
               88  AH-ENTRY                 VALUE 'AH'.
               88  AH-RETURN                VALUE 'AR'.
           05  AH-REQUEST-ID            PIC X(16).
           05  AH-ACCOUNT-NO            PIC X(10).
      *    D = DEPOSIT (PULL FROM THE CLIENT BANK, NACHA TXN 27)
      *    W = WITHDRAWAL (PUSH TO THE CLIENT BANK, NACHA TXN 22)
           05  AH-DIRECTION             PIC X(1).
               88  AH-DEPOSIT               VALUE 'D'.
               88  AH-WITHDRAWAL            VALUE 'W'.
           05  AH-AMOUNT                PIC S9(13)V99   COMP-3.
           05  AH-SAME-DAY              PIC X(1).
           05  AH-SUBMIT-TIME           PIC 9(6).
           05  AH-ROUTING               PIC X(9).
           05  AH-BANK-ACCT             PIC X(17).
           05  AH-NAME                  PIC X(22).
      *    RETURNS: ORIGINAL REQUEST ID + NACHA RETURN REASON (R01..)
           05  AH-ORIG-REQ              PIC X(16).
           05  AH-RETURN-CODE           PIC X(3).
           05  FILLER                   PIC X(89).
