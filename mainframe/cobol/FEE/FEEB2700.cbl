      *================================================================*
      * FEEB2700 - INVOICE GENERATION: INVOICE EXTRACT TO RPT          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JFEEINVC STEP FI010, DAILY AFTER THE BILLING, TERMINATION  *
      * REFUND AND FLOW RUNS. THE INVOICES THEMSELVES ARE WRITTEN TO   *
      * WCL.FEE.INVOICE.KSDS BY FEEB2300 (Q QUARTERLY, N NEW ACCOUNT), *
      * FEEB2400 (T TERMINATION REFUND) AND LATER BILLING STEPS.       *
      * EVERY INVOICE ISSUED ON THE BUSINESS DATE (FI-ISSUE-DATE) IS   *
      * EXTRACTED FOR THE RPT STATEMENTS AND NOTICES WITH THE CLIENT,  *
      * HOUSEHOLD, ACCOUNT TYPE AND A KIND:                            *
      *   BILL  Q / N   ADVISORY FEE BILLED IN ADVANCE                 *
      *   RFND  T       TERMINATION REFUND (NEGATIVE, FEE-BR-031)      *
      *   FLOW  F       SIGNIFICANT FLOW ADJUSTMENT (FEE-BR-032)       *
      *   OTHR  OTHER BILL TYPES                                       *
      * ONE IV RECORD (FEECINVR) PER INVOICE TO IVRAW AND              *
      * WCL.FEE.INVCUR (FEE DECISION REPORT), FRAMED HD/TL (COUNT AND  *
      * AMOUNT HASH).                                                  *
      * REJECTS: INVOICE OF AN UNKNOWN ACCOUNT (SEV 4), BILL INVOICE   *
      *   WITH A NEGATIVE AMOUNT (SEV 4), REFUND INVOICE WITH A        *
      *   POSITIVE AMOUNT (SEV 4), PERIOD END BEFORE PERIOD START      *
      *   (SEV 4), INVOICE WITHOUT AN INVOICE ID (SEV 2).              *
      * RULES : FEE-BR-012, FEE-BR-030, FEE-BR-031, FEE-BR-032         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. FEEB2700.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT INV-FILE     ASSIGN TO INVOICE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS IVF-KEY FILE STATUS IS WS-FS-IV.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT RAW-FILE     ASSIGN TO IVRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO INVCUR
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
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(200).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(200).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY CLICACCT.
       COPY FEECINVC.
       COPY FEECINVR.
       01  WS-FS-IV                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-IV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-CNT.
           05  WS-C-INV                 PIC 9(7) VALUE 0.
           05  WS-C-TODAY               PIC 9(7) VALUE 0.
           05  WS-C-BILL                PIC 9(7) VALUE 0.
           05  WS-C-RFND                PIC 9(7) VALUE 0.
           05  WS-C-FLOW                PIC 9(7) VALUE 0.
           05  WS-C-OTHR                PIC 9(7) VALUE 0.
           05  WS-C-REJ                 PIC 9(7) VALUE 0.
           05  WS-T-BILL                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-RFND                PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-ALL                 PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'FEEB2700' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT INV-FILE ACCT-FILE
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
           DISPLAY 'FEEB2700 INVOICE EXTRACT ' RX-BUS-DATE
                   ' INVOICES ' WS-C-INV
                   ' ISSUED TODAY ' WS-C-TODAY
           DISPLAY 'FEEB2700 BILLS ' WS-C-BILL
                   ' REFUNDS ' WS-C-RFND
                   ' FLOW ADJUSTMENTS ' WS-C-FLOW
                   ' OTHER ' WS-C-OTHR
                   ' REJECTED ' WS-C-REJ
           DISPLAY 'FEEB2700 NET AMOUNT ' WS-ED-AMT
           CLOSE INV-FILE ACCT-FILE RAW-FILE CUR-FILE REJECT-FILE
                 AUDHIST-FILE
           MOVE WS-T-ALL TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-INVOICE.
           INITIALIZE FEE-INVOICE-EXTRACT
           MOVE 'IV' TO IV-REC-TYPE
           MOVE FI-ACCOUNT-NO TO IV-ACCOUNT-NO
           MOVE FI-HOUSEHOLD-ID TO IV-HOUSEHOLD-ID
           MOVE FI-INVOICE-ID TO IV-INVOICE-ID
           MOVE FI-PERIOD TO IV-PERIOD
           MOVE FI-BILL-TYPE TO IV-BILL-TYPE
           MOVE FI-STATUS TO IV-STATUS
           MOVE FI-AMOUNT TO IV-AMOUNT
           MOVE FI-ISSUE-DATE TO IV-ISSUE-DATE
           MOVE FI-PERIOD-START TO IV-PERIOD-START
           MOVE FI-PERIOD-END TO IV-PERIOD-END
           MOVE RX-BUS-DATE TO IV-BUS-DATE
           MOVE RX-RUN-ID TO IV-RUN-ID
           EVALUATE FI-BILL-TYPE
               WHEN 'Q'
               WHEN 'N'
                   MOVE 'BILL' TO IV-KIND
                   MOVE '1' TO IV-SORT-SEQ
                   ADD 1 TO WS-C-BILL
                   ADD FI-AMOUNT TO WS-T-BILL
               WHEN 'T'
                   MOVE 'RFND' TO IV-KIND
                   MOVE '2' TO IV-SORT-SEQ
                   ADD 1 TO WS-C-RFND
                   ADD FI-AMOUNT TO WS-T-RFND
               WHEN 'F'
                   MOVE 'FLOW' TO IV-KIND
                   MOVE '2' TO IV-SORT-SEQ
                   ADD 1 TO WS-C-FLOW
               WHEN OTHER
                   MOVE 'OTHR' TO IV-KIND
                   MOVE '3' TO IV-SORT-SEQ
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
                   MOVE AC-CLIENT-ID TO IV-CLIENT-ID
                   MOVE AC-ACCT-TYPE TO IV-ACCT-TYPE
                   IF IV-HOUSEHOLD-ID = SPACES
                       MOVE AC-HOUSEHOLD-ID TO IV-HOUSEHOLD-ID
                   END-IF
           END-READ
           IF (IV-KIND = 'BILL' AND FI-AMOUNT < 0)
              OR (IV-KIND = 'RFND' AND FI-AMOUNT > 0)
               ADD 1 TO WS-C-REJ
               MOVE 'FEE-BR-031' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE FI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FI-AMOUNT' TO ER-FIELD-NAME
               MOVE 'INVOICE AMOUNT SIGN DOES NOT MATCH ITS BILL TYPE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF FI-PERIOD-END < FI-PERIOD-START
               ADD 1 TO WS-C-REJ
               MOVE 'FEE-BR-012' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE FI-INVOICE-ID TO ER-RECORD-KEY
               MOVE 'FI-PERIOD-END' TO ER-FIELD-NAME
               MOVE 'INVOICE PERIOD END BEFORE PERIOD START'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           IF FI-INVOICE-ID = SPACES
               MOVE 'FEE-BR-012' TO ER-RULE-ID
               MOVE 2 TO ER-SEVERITY
               MOVE FI-ACCOUNT-NO TO ER-RECORD-KEY
               MOVE 'FI-INVOICE-ID' TO ER-FIELD-NAME
               MOVE 'INVOICE WITHOUT AN INVOICE ID' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF
           WRITE RAW-OUT FROM FEE-INVOICE-EXTRACT
           WRITE CUR-OUT FROM FEE-INVOICE-EXTRACT
           ADD 1 TO WS-WRITE-CNT.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'INVOICES'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '0' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'INVOICES'    TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-TODAY    TO FH-CTL-COUNT
           MOVE WS-T-ALL      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:199)
           MOVE '4' TO RAW-OUT(200:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
