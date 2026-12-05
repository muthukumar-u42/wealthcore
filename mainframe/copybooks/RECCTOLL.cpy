      *================================================================*
      * RECCTOLL - RECU1120 TOLERANCE EVALUATOR LINKAGE (REC-BR-010)   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * TL-TYPE: A ABSOLUTE (QTY, CASH, NET AMOUNT, AI)                *
      *          P RELATIVE PERCENT OF SIDE A (PRICE)                  *
      *================================================================*
       01  REC-TOL-PARMS.
           05  TL-TYPE                  PIC X(1).
           05  TL-VAL-A                 PIC S9(13)V9(6) COMP-3.
           05  TL-VAL-B                 PIC S9(13)V9(6) COMP-3.
           05  TL-TOL                   PIC S9(9)V9(6)  COMP-3.
           05  TL-DIFF                  PIC S9(13)V9(6) COMP-3.
           05  TL-PCT                   PIC S9(5)V9(6)  COMP-3.
           05  TL-WITHIN                PIC X(1).
               88  TL-IN                    VALUE 'Y'.
               88  TL-OUT                   VALUE 'N'.
