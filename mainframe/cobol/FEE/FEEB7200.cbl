      *================================================================*
      * FEEB7200 - BILLING EXTRACT TO RPT                              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEBILX STEP FB010, DAILY AFTER THE INVOICE EXTRACT.      *
      * EVERY FEE INVOICE ISSUED ON THE BUSINESS DATE (FI-ISSUE-DATE)  *
      * IS EXTRACTED FOR THE RPT STATEMENTS WITH CLIENT, HOUSEHOLD,    *
      * ACCOUNT TYPE, KIND AND INVOICE STATUS:                         *
      *   BILL  Q / N   ADVISORY FEE BILLED IN ADVANCE; THE BILLING    *
      *     DETAIL (WCL.FEE.JFEEBILL.BILLDTL, ALL GENERATIONS) OF THE  *
      *     ACCOUNT, PERIOD AND BILL TYPE GIVES BILLABLE AND EXCLUDED  *
      *     AUM, HOUSEHOLD AUM, ANNUAL FEE ALLOCATED, DAYS BILLED,     *
      *     GROSS FEE, MINIMUM AND CAP ADJUSTMENTS (FEE-BR-013) AND    *
      *     THE NET FEE (FEE DISCLOSURE, RPT-BR-004).                  *
      *   RFND  T       TERMINATION REFUND (NEGATIVE, FEE-BR-031)      *
      *   FLOW  F       SIGNIFICANT FLOW ADJUSTMENT (FEE-BR-032)       *
      *   OTHR  OTHER BILL TYPES                                       *
      * ONE BX RECORD (FEECBLRX) PER INVOICE TO BXRAW AND              *
      * WCL.FEE.BILXCUR (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND *
      * AMOUNT HASH).                                                  *
      * REJECTS: INVOICE OF AN UNKNOWN ACCOUNT (SEV 4), BILL INVOICE   *
      *   WITHOUT BILLING DETAIL (SEV 2), BILLING DETAIL NET FEE       *
      *   DIFFERENT FROM THE INVOICE AMOUNT (SEV 4).                   *
      * RULES : FEE-BR-012, FEE-BR-013, FEE-BR-030, FEE-BR-031,        *
      *         FEE-BR-032, RPT-BR-002, RPT-BR-004                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB7200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT OPTIONAL DTL-FILE ASSIGN TO BILLDTL
               ORGANIZATION IS SEQUENTIAL
               FILE STATUS IS WS-FS-DT.
           SELECT RAW-FILE     ASSIGN TO BXRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO BILXCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  INV-FILE.
       01  IVF-REC.
           05  IVF-KEY                  PIC X(17).
           05  FILLER                   PIC X(133).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  DTL-FILE RECORDING MODE F.
       01  DTL-IN                       PIC X(200).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(250).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY FEECINVC.
       COPY FEECBDTL.
       COPY FEECBLRX.
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-DT                     PIC X(2).
       01  WS-IV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-DT-EOF                    PIC X(1) VALUE 'N'.
       01  WS-DT-FOUND                  PIC X(1) VALUE 'N'.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-INV                 PIC 9(7) VALUE 0.
           05  WS-C-TODAY               PIC 9(7) VALUE 0.
           05  WS-C-BILL                PIC 9(7) VALUE 0.
           05  WS-C-RFND                PIC 9(7) VALUE 0.
           05  WS-C-FLOW                PIC 9(7) VALUE 0.
           05  WS-C-OTHR                PIC 9(7) VALUE 0.
           05  WS-C-NODT                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-BILL                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-RFND                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-ALL                 PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB7200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT INV-FILE ACCT-FILE DTL-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF (WS-FS-IV NOT = '00' AND WS-FS-IV NOT = '97')
              OR WS-FS-AC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON INVOICE/CLIACCT' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-IV-EOF = 'Y'
               READ INV-FILE NEXT INTO FEE-INVOICE-REC
                   AT END MOVE 'Y' TO WS-IV-EOF
               END-READ
               IF WS-IV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   ADD 1 TO WS-C-INV
                   IF FI-ISSUE-DATE = RX-BUS-DATE
                       ADD 1 TO WS-C-TODAY
                       PERFORM 2000-ONE-INVOICE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           MOVE WS-T-ALL TO WS-ED-AMT
           DISPLAY 'FEEB7200 BILLING EXTRACT ' RX-BUS-DATE
                   ' INVOICES ' WS-C-INV
                   ' ISSUED TODAY ' WS-C-TODAY
           DISPLAY 'FEEB7200 BILLS ' WS-C-BILL
                   ' REFUNDS ' WS-C-RFND
                   ' FLOW ADJUSTMENTS ' WS-C-FLOW
                   ' OTHER ' WS-C-OTHR
                   ' BILLS WITHOUT DETAIL ' WS-C-NODT
                   ' REJECTED ' WS-C-REJ
           DISPLAY 'FEEB7200 NET AMOUNT ' WS-ED-AMT
           CLOSE INV-FILE ACCT-FILE DTL-FILE RAW-FILE CUR-FILE
                 REJECT-FILE AUDHIST-FILE
           MOVE WS-T-ALL TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-INVOICE.
           INITIALIZE FEE-BILLING-EXTRACT
           MOVE 'BX' TO BX-REC-TYPE
           MOVE FI-ACCOUNT-NO TO BX-ACCOUNT-NO
           MOVE FI-HOUSEHOLD-ID TO BX-HOUSEHOLD-ID
           MOVE FI-INVOICE-ID TO BX-INVOICE-ID
           MOVE FI-PERIOD TO BX-PERIOD
           MOVE FI-BILL-TYPE TO BX-BILL-TYPE
           MOVE FI-STATUS TO BX-STATUS
           MOVE FI-AMOUNT TO BX-AMOUNT
           MOVE FI-ISSUE-DATE TO BX-ISSUE-DATE
           MOVE FI-PERIOD-START TO BX-PERIOD-START
           MOVE FI-PERIOD-END TO BX-PERIOD-END
           MOVE RX-BUS-DATE TO BX-BUS-DATE
           MOVE RX-RUN-ID TO BX-RUN-ID
           MOVE 'NA' TO BX-RESULT
           EVALUATE FI-BILL-TYPE
               WHEN 'Q'
               WHEN 'N'
                   MOVE 'BILL' TO BX-KIND
                   MOVE '1' TO BX-SORT-SEQ
                   ADD 1 TO WS-C-BILL
                   ADD FI-AMOUNT TO WS-T-BILL
                   PERFORM 3000-FIND-DETAIL
               WHEN 'T'
                   MOVE 'RFND' TO BX-KIND
                   MOVE '2' TO BX-SORT-SEQ
                   ADD 1 TO WS-C-RFND
                   ADD FI-AMOUNT TO WS-T-RFND
               WHEN 'F'
                   MOVE 'FLOW' TO BX-KIND
                   MOVE '2' TO BX-SORT-SEQ
                   ADD 1 TO WS-C-FLOW
               WHEN OTHER
                   MOVE 'OTHR' TO BX-KIND
                   MOVE '3' TO BX-SORT-SEQ
                   ADD 1 TO WS-C-OTHR
           END-EVALUATE
           ADD FI-AMOUNT TO WS-T-ALL
           MOVE FI-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   ADD 1 TO WS-C-REJ
                   MOVE 'FEE-BR-012' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE FI-ACCOUNT-NO TO ER-RECORD-KEY
                   MOVE 'FI-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE 'INVOICE OF AN UNKNOWN ACCOUNT' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               NOT INVALID KEY
                   MOVE AC-CLIENT-ID TO BX-CLIENT-ID
                   MOVE AC-ACCT-TYPE TO BX-ACCT-TYPE
                   IF BX-HOUSEHOLD-ID = SPACES
                       MOVE AC-HOUSEHOLD-ID TO BX-HOUSEHOLD-ID
                   END-IF
           END-READ
           WRITE RAW-OUT FROM FEE-BILLING-EXTRACT
           WRITE CUR-OUT FROM FEE-BILLING-EXTRACT
           ADD 1 TO WS-WRITE-CNT.
      *> BILLING DETAIL OF THE ACCOUNT, PERIOD AND BILL TYPE
       3000-FIND-DETAIL.
           MOVE 'N' TO WS-DT-FOUND
           IF WS-FS-DT = '00' OR WS-FS-DT = '97'
               CLOSE DTL-FILE
               OPEN INPUT DTL-FILE
               MOVE 'N' TO WS-DT-EOF
               PERFORM UNTIL WS-DT-EOF = 'Y' OR WS-DT-FOUND = 'Y'
                   READ DTL-FILE INTO FEE-BILL-DETAIL
                       AT END MOVE 'Y' TO WS-DT-EOF
                   END-READ
                   IF WS-DT-EOF NOT = 'Y'
                      AND FD-ACCOUNT-NO = FI-ACCOUNT-NO
                      AND FD-PERIOD = FI-PERIOD
                      AND FD-BILL-TYPE = FI-BILL-TYPE
                       MOVE 'Y' TO WS-DT-FOUND
                   END-IF
               END-PERFORM
           END-IF
           IF WS-DT-FOUND = 'Y'
               MOVE 'DETL' TO BX-RESULT
               MOVE FD-SCHED-ID TO BX-SCHED-ID
               MOVE FD-BILLABLE-AUM TO BX-BILLABLE-AUM
               MOVE FD-EXCLUDED-AUM TO BX-EXCLUDED-AUM
               MOVE FD-HH-AUM TO BX-HH-AUM
               MOVE FD-ANNUAL-ALLOC TO BX-ANNUAL-ALLOC
               MOVE FD-DAYS TO BX-DAYS
               MOVE FD-YEAR-DAYS TO BX-YEAR-DAYS
               MOVE FD-GROSS-FEE TO BX-GROSS-FEE
               MOVE FD-MIN-ADJ TO BX-MIN-ADJ
               MOVE FD-CAP-ADJ TO BX-CAP-ADJ
               MOVE FD-NET-FEE TO BX-NET-FEE
               IF FD-NET-FEE NOT = FI-AMOUNT
                   ADD 1 TO WS-C-REJ
                   MOVE 'FEE-BR-013' TO ER-RULE-ID
                   MOVE 4 TO ER-SEVERITY
                   MOVE FI-INVOICE-ID TO ER-RECORD-KEY
                   MOVE 'FD-NET-FEE' TO ER-FIELD-NAME
                   MOVE 'BILLING DETAIL NET FEE <> INVOICE AMOUNT'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
               END-IF
           ELSE
               MOVE 'NODT' TO BX-RESULT
               ADD 1 TO WS-C-NODT
               ADD 1 TO WS-C-REJ
               MOVE 'FEE-BR-012' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE FI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FI-INVOICE-ID' TO ER-FIELD-NAME
               MOVE 'BILL INVOICE WITHOUT BILLING DETAIL'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'BILLEXTR'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:249)
           MOVE '0' TO RAW-OUT(250:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'BILLEXTR'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-TODAY    TO FH-CTL-COUNT
           MOVE WS-T-ALL      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:249)
           MOVE '4' TO RAW-OUT(250:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
