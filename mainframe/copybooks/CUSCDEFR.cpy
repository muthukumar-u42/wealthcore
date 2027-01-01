      *================================================================*
      * CUSCDEFR - DEFICIT RESOLUTION INSTRUCTION  LRECL 140           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE INSTRUCTION FOR A SEGREGATION DEFICIT. FRAMED HD/TL.       *
      * DR-ACTION: FTR MOVE FROM FAIL-TO-RECEIVE, BNKL RELEASE FROM    *
      * BANK LOAN, STKL RECALL FROM STOCK LOAN, BUYI BUY-IN OF AN     *
      * OPEN FTD OLDER THAN 30 BUSINESS DAYS, TRAN LEGEND NOT YET     *
      * REMOVED, NONE NO SOURCE AVAILABLE. CUS-BR-013.                 *
      *================================================================*
       01  CUS-DEFR-REC.
           05  DR-REC-TYPE              PIC X(2).
           05  DR-ACCOUNT-NO            PIC X(10).
           05  DR-SECURITY-ID           PIC X(12).
           05  DR-BUS-DATE              PIC 9(8).
           05  DR-DEFICIT               PIC S9(13)V9(4) COMP-3.
           05  DR-QTY                   PIC S9(13)V9(4) COMP-3.
           05  DR-ACTION                PIC X(4).
           05  DR-ESCALATE              PIC X(1).
           05  DR-REASON                PIC X(30).
           05  FILLER                   PIC X(55).
