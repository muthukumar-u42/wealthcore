      *================================================================*
      * ADVCFCLW - FEE-REFUND CLAWBACK RESULT (ADVB4300)               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 180. ONE RECORD PER ADVISOR LEG OF A TERMINATION FEE     *
      * REFUND CREDITED ON THE BUSINESS DATE (ADV-BR-042).             *
      * FC-RESULT: LOAD CLAWBACK LEG WRITTEN TO WCL.ADV.PROD.KSDS      *
      *              (SOURCE CLAW, NEGATIVE CREDIT, STATUS L);         *
      *   DUP  CLAWBACK KEY ALREADY PRESENT (RERUN), NOTHING ADDED;    *
      *   NORG NO FEE-BASED PRODUCTION LEG FOR THE ORIGINAL BILL;      *
      *   STALE REFUND RESULT OF ANOTHER BUSINESS DATE;                *
      *   REJ  REFUND NOT POSITIVE, OR REFUND ABOVE THE ORIGINAL       *
      *        FEE CREDIT.                                             *
      * FILES WCL.ADV.JADVFRCL.FRCLAW(+1) AND WCL.ADV.FRCLCUR ARE      *
      * FRAMED BY HD/TL (WCSU0030). FC-SORT-SEQ: 0 HD, 1 LOAD,         *
      * 2 DUP, 3 NORG/STALE/REJ, 4 TL.                                 *
      *================================================================*
       01  ADV-FEE-CLAW-REC.
           05  FC-REC-TYPE              PIC X(2).
           05  FC-ADVISOR-ID            PIC X(8).
           05  FC-ACCOUNT-NO            PIC X(10).
           05  FC-REFUND-INV            PIC X(16).
           05  FC-ORIG-INV              PIC X(16).
           05  FC-PERIOD                PIC 9(6).
           05  FC-ORIG-PERIOD           PIC 9(6).
           05  FC-LEG-NO                PIC 9(1).
           05  FC-ROLE                  PIC X(1).
           05  FC-SPLIT-PCT             PIC S9(3)V9(4) COMP-3.
           05  FC-REFUND                PIC S9(13)V99 COMP-3.
           05  FC-CREDIT                PIC S9(9)V99 COMP-3.
           05  FC-ORIG-RATE             PIC S9(1)V9(4) COMP-3.
           05  FC-BUS-DATE              PIC 9(8).
           05  FC-RESULT                PIC X(5).
           05  FC-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(63).
           05  FC-SORT-SEQ              PIC X(1).
