      *================================================================*
      * WCTRDREC - WEALTHCORE COMMON TRADE RECORD  LAYOUT VERSION 200  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.        *
      * LICENSED UNDER THE APACHE LICENSE 2.0. ILLUSTRATIVE LAYOUT.   *
      * FIXED LRECL 3000. USED BYTES 2600. AUGMENTED BY STAGES.   *
      *================================================================*
       01  WC-TRADE-RECORD.
           05  TR-HEADER.
              10  TR-REC-TYPE                PIC X(2).
              10  TR-LAYOUT-VER              PIC 9(3).
              10  TR-TRADE-ID                PIC X(20).
              10  TR-ORIG-TRADE-ID           PIC X(20).
              10  TR-REVERSAL-IND            PIC X(1).
              10  TR-BUS-DATE                PIC 9(8).
              10  TR-ORIGIN-RUN-ID           PIC X(16).
              10  TR-CURR-STAGE              PIC X(3).
              10  TR-CURR-STATUS             PIC X(2).
              10  TR-LAST-UPD-TS             PIC X(26).
              10  TR-UPD-SEQ                 PIC S9(9) COMP.
              10  TR-CORREL-ID               PIC X(36).
           05  TR-ORD-SECTION.
              10  TR-ORDER-ID                PIC X(16).
              10  TR-ORDER-DATE              PIC 9(8).
              10  TR-ORDER-TIME              PIC 9(9).
              10  TR-CHANNEL                 PIC X(2).
              10  TR-ACCOUNT-NO              PIC X(10).
              10  TR-CLIENT-ID               PIC X(10).
              10  TR-HOUSEHOLD-ID            PIC X(10).
              10  TR-ACCT-TYPE               PIC X(2).
              10  TR-SIDE                    PIC X(2).
              10  TR-SECURITY-ID             PIC X(12).
              10  TR-CUSIP                   PIC X(9).
              10  TR-SYMBOL                  PIC X(10).
              10  TR-ASSET-CLASS             PIC X(2).
              10  TR-PRICE-MULT              PIC S9(5)V9(4) COMP-3.
              10  TR-ORDER-TYPE              PIC X(2).
              10  TR-LIMIT-PRICE             PIC S9(9)V9(6) COMP-3.
              10  TR-TIF                     PIC X(3).
              10  TR-ORDER-QTY               PIC S9(13)V9(4) COMP-3.
              10  TR-SOLICITED-IND           PIC X(1).
              10  TR-DISCRETION-IND          PIC X(1).
              10  TR-CAPACITY                PIC X(1).
              10  TR-AML-RESULT              PIC X(2).
              10  TR-SUIT-RESULT             PIC X(2).
              10  TR-SUIT-HIT-CNT            PIC S9(4) COMP.
              10  TR-SUIT-HIT                OCCURS 5 TIMES.
                 15  TR-SUIT-RULE            PIC X(8).
              10  TR-CONC-PCT-POST           PIC S9(3)V9(4) COMP-3.
              10  TR-APPROVER-ID             PIC X(8).
              10  TR-APPROVAL-TS             PIC X(26).
           05  TR-TRD-SECTION.
              10  TR-TRADE-DATE              PIC 9(8).
              10  TR-EXEC-CNT                PIC S9(4) COMP.
              10  TR-EXEC                    OCCURS 10 TIMES.
                 15  TR-EXEC-ID              PIC X(16).
                 15  TR-EXEC-QTY             PIC S9(13)V9(4) COMP-3.
                 15  TR-EXEC-PRICE           PIC S9(9)V9(6) COMP-3.
                 15  TR-EXEC-TIME            PIC 9(9).
                 15  TR-EXEC-MIC             PIC X(4).
              10  TR-FILLED-QTY              PIC S9(13)V9(4) COMP-3.
              10  TR-AVG-PRICE               PIC S9(9)V9(6) COMP-3.
              10  TR-PRINCIPAL               PIC S9(13)V99 COMP-3.
              10  TR-ACCRUED-INT             PIC S9(11)V99 COMP-3.
              10  TR-COMMISSION              PIC S9(9)V99 COMP-3.
              10  TR-SEC-FEE                 PIC S9(7)V99 COMP-3.
              10  TR-TAF-FEE                 PIC S9(7)V99 COMP-3.
              10  TR-OTHER-FEE               PIC S9(7)V99 COMP-3.
              10  TR-NET-AMOUNT              PIC S9(13)V99 COMP-3.
              10  TR-CONFIRM-NO              PIC X(12).
              10  TR-CONFIRM-STATUS          PIC X(1).
              10  TR-ADV-SPLIT-CNT           PIC S9(4) COMP.
              10  TR-ADV-SPLIT               OCCURS 4 TIMES.
                 15  TR-ADV-ID               PIC X(8).
                 15  TR-ADV-ROLE             PIC X(1).
                 15  TR-ADV-SPLIT-PCT        PIC S9(3)V9(4) COMP-3.
                 15  TR-ADV-CREDIT-AMT       PIC S9(9)V99 COMP-3.
           05  TR-STL-SECTION.
              10  TR-SETTLE-DATE             PIC 9(8).
              10  TR-SETTLE-METHOD           PIC X(4).
              10  TR-SSI-ID                  PIC X(12).
              10  TR-DTC-PART                PIC X(4).
              10  TR-CONTRA-ID               PIC X(8).
              10  TR-STL-INSTR-ID            PIC X(16).
              10  TR-STL-STATUS              PIC X(2).
              10  TR-ACT-SETTLE-DATE         PIC 9(8).
              10  TR-FAIL-AGE                PIC S9(3) COMP-3.
              10  TR-FAIL-REASON             PIC X(4).
              10  TR-CLOSEOUT-DEADLINE       PIC 9(8).
           05  TR-POS-SECTION.
              10  TR-LOT-ACTION              PIC X(1).
              10  TR-LOT-METHOD              PIC X(4).
              10  TR-LOT-ID                  PIC X(16).
              10  TR-LOTS-RELIEVED           PIC S9(4) COMP.
              10  TR-COST-BASIS              PIC S9(13)V99 COMP-3.
              10  TR-BASIS-PER-UNIT          PIC S9(9)V9(6) COMP-3.
              10  TR-RGL-ST                  PIC S9(13)V99 COMP-3.
              10  TR-RGL-LT                  PIC S9(13)V99 COMP-3.
              10  TR-WASH-DISALLOWED         PIC S9(11)V99 COMP-3.
              10  TR-COVERED-IND             PIC X(1).
              10  TR-POS-QTY-AFTER           PIC S9(13)V9(4) COMP-3.
           05  TR-CSH-SECTION.
              10  TR-CASH-MOVE-ID            PIC X(16).
              10  TR-CASH-BUCKET             PIC X(1).
              10  TR-CASH-MOVE-AMT           PIC S9(13)V99 COMP-3.
              10  TR-SWEEP-REDEEM            PIC S9(13)V99 COMP-3.
              10  TR-CASH-BAL-AFTER          PIC S9(13)V99 COMP-3.
              10  TR-MARGIN-DEBIT-AFTER      PIC S9(13)V99 COMP-3.
              10  TR-CASH-VALUE-DATE         PIC 9(8).
           05  TR-GLX-SECTION.
              10  TR-JE-BATCH-ID             PIC X(16).
              10  TR-JE-POST-DATE            PIC 9(8).
              10  TR-JE-CNT                  PIC S9(4) COMP.
              10  TR-JE-LINE                 OCCURS 8 TIMES.
                 15  TR-JE-GL-ACCT           PIC X(10).
                 15  TR-JE-DRCR              PIC X(1).
                 15  TR-JE-AMOUNT            PIC S9(13)V99 COMP-3.
                 15  TR-JE-COST-CTR          PIC X(6).
              10  TR-JE-DR-TOTAL             PIC S9(15)V99 COMP-3.
              10  TR-JE-CR-TOTAL             PIC S9(15)V99 COMP-3.
           05  TR-FEE-ADV-SECTION.
              10  TR-FEE-SCHED-ID            PIC X(8).
              10  TR-FEE-WAIVER-CD           PIC X(2).
              10  TR-FEE-DISCOUNT-AMT        PIC S9(9)V99 COMP-3.
              10  TR-PAYOUT-CNT              PIC S9(4) COMP.
              10  TR-PAYOUT                  OCCURS 4 TIMES.
                 15  TR-PAY-ADV-ID           PIC X(8).
                 15  TR-PAY-GRID-RATE        PIC S9(1)V9(4) COMP-3.
                 15  TR-PAY-AMT              PIC S9(9)V99 COMP-3.
                 15  TR-PAY-PERIOD           PIC 9(6).
                 15  TR-PAY-CLAWBACK-IND     PIC X(1).
           05  TR-REC-SECTION.
              10  TR-REC-RUN-ID              PIC X(16).
              10  TR-REC-STATUS              PIC X(2).
              10  TR-REC-BREAK-ID            PIC X(16).
              10  TR-REC-BREAK-AMT           PIC S9(13)V99 COMP-3.
              10  TR-REC-CLOSE-DATE          PIC 9(8).
           05  TR-AUDIT-TRAIL                OCCURS 12 TIMES.
              10  TR-AUD-STAGE               PIC X(3).
              10  TR-AUD-STATUS              PIC X(2).
              10  TR-AUD-TS                  PIC X(26).
              10  TR-AUD-BUS-DATE            PIC 9(8).
              10  TR-AUD-RUN-ID              PIC X(16).
              10  TR-AUD-JOB                 PIC X(8).
              10  TR-AUD-PGM                 PIC X(8).
              10  TR-AUD-CTL-CNT             PIC S9(9) COMP.
              10  TR-AUD-CTL-AMT             PIC S9(15)V99 COMP-3.
           05  FILLER                       PIC X(400).
