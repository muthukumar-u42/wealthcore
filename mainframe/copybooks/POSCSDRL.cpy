      *================================================================*
      * POSCSDRL - SETTLEMENT-DATE ROLL JOURNAL                        *
      *            WCx.POS.SDROLL.KSDS LRECL 100, KEY SR-TRADE-ID (20) *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE ROW PER SETTLED TRADE ROLLED INTO PM-SD-QTY (POSB1150), SO *
      * A RERUN OF JPOSSDRL ON THE SAME SETTLED GENERATION ROLLS       *
      * NOTHING TWICE.                                                 *
      *================================================================*
       01  POS-SDROLL-REC.
           05  SR-TRADE-ID              PIC X(20).
           05  SR-ACCOUNT-NO            PIC X(10).
           05  SR-SECURITY-ID           PIC X(12).
           05  SR-SIDE                  PIC X(2).
           05  SR-QTY-DELTA             PIC S9(13)V9(4) COMP-3.
           05  SR-SD-AFTER              PIC S9(13)V9(4) COMP-3.
           05  SR-BUS-DATE              PIC 9(8).
           05  SR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(14).
