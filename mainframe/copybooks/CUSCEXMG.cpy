      *================================================================*
      * CUSCEXMG - EXCESS MARGIN SECURITIES  LRECL 120                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE MARGIN ACCOUNT. EX-EXCESS = MAX(0, EX-MV - 1.40 * DEBIT).  *
      * CUS-BR-011. FILE IS FRAMED BY HD/TL FROM WCFILHDR.             *
      *================================================================*
       01  CUS-EXMG-REC.
           05  EX-REC-TYPE              PIC X(2).
           05  EX-ACCOUNT-NO            PIC X(10).
           05  EX-BUS-DATE              PIC 9(8).
           05  EX-ACCT-TYPE             PIC X(2).
           05  EX-MV                    PIC S9(13)V99 COMP-3.
           05  EX-DEBIT                 PIC S9(13)V99 COMP-3.
           05  EX-PLEDGE                PIC S9(13)V99 COMP-3.
           05  EX-EXCESS                PIC S9(13)V99 COMP-3.
           05  FILLER                   PIC X(66).
