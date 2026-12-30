      *================================================================*
      * FEECPROD - FEE-BASED PRODUCTION CREDIT TO ADV (FEEB7100)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 200. ONE RECORD PER ADVISOR SPLIT LEG OF AN ADVISORY FEE *
      * COLLECTED ON THE BUSINESS DATE (ADV-BR-011: FEE-BASED CREDIT = *
      * COLLECTED ADVISORY FEE, ALLOCATED BY THE ACCOUNT'S SPLIT       *
      * AGREEMENT). FP-SOURCE: COLL COLLECTED BY FEEB3100 FROM THE     *
      * BILLED ACCOUNT (PAID), PAYR COLLECTED BY FEEB3200 FROM THE     *
      * DESIGNATED PAYING ACCOUNT (PPAY).                              *
      * FP-RESULT: CRED CREDIT ALLOCATED BY THE SPLIT AGREEMENT;       *
      *   DFLT NO ACTIVE SPLIT AGREEMENT, 100% TO THE PRIMARY ADVISOR  *
      *   (TRD-BR-040).                                                *
      * FILES WCL.FEE.JFEEPROD.FEEPROD(+1) AND WCL.FEE.PRODCUR ARE     *
      * FRAMED BY HD/TL (WCSU0030). FP-SORT-SEQ: 0 HD, 1 CRED,         *
      * 2 DFLT, 4 TL.                                                  *
      *================================================================*
       01  FEE-PROD-EXTRACT.
           05  FP-REC-TYPE              PIC X(2).
           05  FP-ADVISOR-ID            PIC X(8).
           05  FP-ACCOUNT-NO            PIC X(10).
           05  FP-REP-CODE              PIC X(8).
           05  FP-INVOICE-ID            PIC X(16).
           05  FP-PERIOD                PIC X(6).
           05  FP-BILL-TYPE             PIC X(1).
           05  FP-SOURCE                PIC X(4).
           05  FP-LEG-NO                PIC 9(1).
           05  FP-ROLE                  PIC X(1).
           05  FP-SPLIT-PCT             PIC S9(3)V9(4) COMP-3.
           05  FP-COLLECTED             PIC S9(13)V99 COMP-3.
           05  FP-CREDIT                PIC S9(13)V99 COMP-3.
           05  FP-HOUSEHOLD-ID          PIC X(10).
           05  FP-CLIENT-ID             PIC X(10).
           05  FP-BUS-DATE              PIC 9(8).
           05  FP-RESULT                PIC X(4).
           05  FP-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(74).
           05  FP-SORT-SEQ              PIC X(1).
