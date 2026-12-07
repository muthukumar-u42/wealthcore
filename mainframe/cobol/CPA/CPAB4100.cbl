      *================================================================*
      * CPAB4100 - PAY-DATE POSTING OF CASH DISTRIBUTIONS              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCPAPAYD STEP CP010 (PREOPEN 06:46 ET, AFTER JCSHSETL).    *
      * FOR EVERY ENTITLED CASH DIVIDEND WHOSE PAY DATE IS TODAY (OR   *
      * EARLIER AND STILL UNPAID), EACH ENTITLEMENT IN STATUS CALC:    *
      *   CSH : NET CASH CREDITED TO THE FREE-CASH BUCKET OF           *
      *         WCx.CSH.BALANCE (MOVE TYPE CDIV, SWEPT TONIGHT);       *
      *         NO CASH BALANCE RECORD -> RC 8, LEFT UNPAID            *
      *   ENTL: STATUS PAID, PAYING RUN ID STAMPED                     *
      * WHEN EVERY ENTITLEMENT IS PAID THE EVENT MOVES TO PAID.        *
      * GL (CPA-BR-050, EVENT CPADIVPY, ONE REQUEST PER EVENT):        *
      *   DR 1000-00 GROSS (CASH FROM DTC)  CR 1100-00 GROSS           *
      *   DR 2280-00 GROSS (ACCRUED AT RECORD DATE BY JCPAENTL)        *
      *   CR 2200-00 NET (PAYABLE TO CUSTOMERS = CSH FREE CREDIT)      *
      *   CR 2320-00 WITHHOLDING (TAX WITHHELD PAYABLE)                *
      * RESTART: FROM THE TOP (PAID ENTITLEMENTS ARE SKIPPED).         *
      * I-O : CPAEVNT, CPAENTL, CSHBAL  OUT: MOVES(+1), GLPOSTIN(+1)   *
      * RULES: CPA-BR-050                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CPAB4100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT EVT-FILE     ASSIGN TO CPAEVNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS EVF-KEY FILE STATUS IS WS-FS-EV.
           SELECT ENTL-FILE    ASSIGN TO CPAENTL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ENF-KEY FILE STATUS IS WS-FS-EN.
           SELECT BAL-FILE     ASSIGN TO CSHBAL
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS CBF-KEY FILE STATUS IS WS-FS-CB.
           SELECT MOVE-FILE    ASSIGN TO MOVES
               ORGANIZATION IS SEQUENTIAL.
           SELECT GLPOST-FILE  ASSIGN TO GLPOSTIN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  EVT-FILE.
       01  EVF-REC.
           05  EVF-KEY                  PIC X(16).
           05  FILLER                   PIC X(224).
       FD  ENTL-FILE.
       01  ENF-REC.
           05  ENF-KEY                  PIC X(26).
           05  FILLER                   PIC X(174).
       FD  BAL-FILE.
       01  CBF-REC.
           05  CBF-KEY                  PIC X(10).
           05  FILLER                   PIC X(190).
       FD  MOVE-FILE RECORDING MODE F.
       01  MOVE-OUT                     PIC X(150).
       FD  GLPOST-FILE RECORDING MODE F.
       01  GLPOST-REC                   PIC X(250).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CPACEVNT.
       COPY CPACENTL.
       COPY CSHCBALM.
       COPY CSHCMOVE.
       COPY GLXCPOST.
       COPY WCSEQLNK.
       01  WS-FS-EV                     PIC X(2).
       01  WS-FS-EN                     PIC X(2).
       01  WS-FS-CB                     PIC X(2).
       01  WS-EV-EOF                    PIC X(1) VALUE 'N'.
       01  WS-EN-EOF                    PIC X(1).
       01  WS-OPEN-LEFT                 PIC 9(7).
       01  WS-RUN-GROSS                 PIC S9(13)V99 COMP-3.
       01  WS-RUN-NET                   PIC S9(13)V99 COMP-3.
       01  WS-RUN-WHT                   PIC S9(13)V99 COMP-3.
       01  WS-MV-CNT                    PIC 9(9) VALUE 0.
       01  WS-MV-HASH                   PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-E-AMT                     PIC Z(10)9.99.
       01  WS-E-AMT2                    PIC Z(10)9.99.
       01  WS-E-AMT3                    PIC Z(10)9.99.
       01  WS-CNT.
           05  WS-EVENTS                PIC 9(7) VALUE 0.
           05  WS-PAID                  PIC 9(7) VALUE 0.
           05  WS-ALREADY               PIC 9(7) VALUE 0.
           05  WS-UNPAID                PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CPAB4100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN I-O EVT-FILE ENTL-FILE BAL-FILE
           OPEN OUTPUT MOVE-FILE GLPOST-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-EV NOT = '00' OR WS-FS-EN NOT = '00'
              OR WS-FS-CB NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON CPAEVNT / CPAENTL / CSHBAL'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 8100-HEADERS
           MOVE LOW-VALUES TO EVF-KEY
           START EVT-FILE KEY IS NOT LESS THAN EVF-KEY
               INVALID KEY MOVE 'Y' TO WS-EV-EOF
           END-START
           PERFORM UNTIL WS-EV-EOF = 'Y'
               READ EVT-FILE NEXT INTO CPA-EVENT-REC
                   AT END MOVE 'Y' TO WS-EV-EOF
               END-READ
               IF WS-EV-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF EV-ENTITLED AND EV-CASH-DIV
                      AND EV-PAY-DATE NOT > RX-BUS-DATE
                       PERFORM 1000-ONE-EVENT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILERS
           DISPLAY 'CPAB4100 EVENTS READ ' WS-READ-CNT ' PAYING '
                   WS-EVENTS ' PAID ' WS-PAID ' ALREADY PAID '
                   WS-ALREADY ' LEFT UNPAID ' WS-UNPAID
           MOVE WS-PAID TO WS-CTL-COUNT
           CLOSE EVT-FILE ENTL-FILE BAL-FILE MOVE-FILE GLPOST-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-ONE-EVENT.
           ADD 1 TO WS-EVENTS
           MOVE 0 TO WS-OPEN-LEFT WS-RUN-GROSS WS-RUN-NET WS-RUN-WHT
           MOVE 'N' TO WS-EN-EOF
           MOVE EV-EVENT-ID TO ENF-KEY(1:16)
           MOVE LOW-VALUES  TO ENF-KEY(17:10)
           START ENTL-FILE KEY IS NOT LESS THAN ENF-KEY
               INVALID KEY MOVE 'Y' TO WS-EN-EOF
           END-START
           PERFORM UNTIL WS-EN-EOF = 'Y'
               READ ENTL-FILE NEXT INTO CPA-ENTL-REC
                   AT END MOVE 'Y' TO WS-EN-EOF
               END-READ
               IF WS-EN-EOF NOT = 'Y'
                   IF EN-EVENT-ID NOT = EV-EVENT-ID
                       MOVE 'Y' TO WS-EN-EOF
                   ELSE
                       PERFORM 2000-ONE-ENTITLEMENT
                   END-IF
               END-IF
           END-PERFORM
           IF WS-RUN-GROSS NOT = 0
               PERFORM 3000-GL-REQUEST
           END-IF
           IF WS-OPEN-LEFT = 0
               MOVE 'PAID    ' TO EV-STATUS
               MOVE RX-BUS-DATE TO EV-STATUS-DATE
               MOVE RX-RUN-ID TO EV-LAST-RUN-ID
               MOVE CPA-EVENT-REC TO EVF-REC
               REWRITE EVF-REC
               IF WS-FS-EV NOT = '00'
                   MOVE 'U0106' TO RX-ABEND-CODE
                   MOVE 'REWRITE FAILED ON CPAEVNT' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-WRITE-CNT
           END-IF
           MOVE WS-RUN-GROSS TO WS-E-AMT
           MOVE WS-RUN-NET TO WS-E-AMT2
           MOVE WS-RUN-WHT TO WS-E-AMT3
           DISPLAY 'CPAB4100 ' EV-EVENT-ID ' ' EV-SECURITY-ID
                   ' PAY ' EV-PAY-DATE ' GROSS ' WS-E-AMT ' NET '
                   WS-E-AMT2 ' WHT ' WS-E-AMT3 ' ' EV-STATUS.
       2000-ONE-ENTITLEMENT.
           IF EN-PAID
               ADD 1 TO WS-ALREADY
               EXIT PARAGRAPH
           END-IF
           MOVE EN-ACCOUNT-NO TO CBF-KEY
           READ BAL-FILE INTO CSH-BALANCE-REC
               INVALID KEY
                   ADD 1 TO WS-OPEN-LEFT WS-UNPAID
                   MOVE 'CPA-BR-050' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE SPACES TO ER-RECORD-KEY
                   STRING EN-EVENT-ID ' ' EN-ACCOUNT-NO
                       DELIMITED BY SIZE INTO ER-RECORD-KEY
                   MOVE 'EN-ACCOUNT-NO' TO ER-FIELD-NAME
                   MOVE EN-ACCOUNT-NO TO ER-FIELD-VALUE
                   MOVE 'NO CASH BALANCE RECORD - DISTRIBUTION NOT PAID'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           ADD EN-NET-CASH TO CB-CASH-BAL
           MOVE RX-BUS-DATE TO CB-LAST-MOVE-DATE
           MOVE CSH-BALANCE-REC TO CBF-REC
           REWRITE CBF-REC
           IF WS-FS-CB NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CSHBAL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 2100-RECORD-MOVE
           MOVE 'PAID' TO EN-STATUS
           MOVE RX-RUN-ID TO EN-PAID-RUN-ID
           MOVE CPA-ENTL-REC TO ENF-REC
           REWRITE ENF-REC
           IF WS-FS-EN NOT = '00'
               MOVE 'U0106' TO RX-ABEND-CODE
               MOVE 'REWRITE FAILED ON CPAENTL' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-PAID WS-WRITE-CNT
           ADD EN-GROSS-CASH TO WS-RUN-GROSS
           ADD EN-NET-CASH   TO WS-RUN-NET WS-CTL-AMOUNT
           ADD EN-WHT-AMOUNT TO WS-RUN-WHT
           MOVE EN-NET-CASH TO WS-E-AMT
           DISPLAY 'CPAB4100 CREDIT ' EN-ACCOUNT-NO ' ' EN-EVENT-ID
                   ' NET ' WS-E-AMT ' MOVE ' MV-MOVE-ID.
       2100-RECORD-MOVE.
           INITIALIZE CSH-MOVE-REC
           MOVE 'CSH'       TO SQP-APP
           MOVE 'MOVEID'    TO SQP-NAME
           MOVE RX-BUS-DATE TO SQP-BUS-DATE
           CALL 'WCSU0040' USING WC-SEQ-PARMS
           STRING 'M' RX-BUS-DATE(3:6) SQP-VALUE(2:8)
               DELIMITED BY SIZE INTO MV-MOVE-ID
           MOVE EN-ACCOUNT-NO TO MV-ACCOUNT-NO
           MOVE 'CDIV'        TO MV-TYPE
           MOVE 'C'           TO MV-BUCKET
           MOVE EN-NET-CASH   TO MV-AMOUNT
           MOVE 0             TO MV-SWEEP-REDEEM
           COMPUTE MV-BAL-AFTER = CB-CASH-BAL + CB-SWEEP-BAL
                                - CB-MARGIN-DEBIT
           MOVE RX-BUS-DATE   TO MV-VALUE-DATE
           MOVE 'CPA'         TO MV-SOURCE-APP
           MOVE EN-EVENT-ID   TO MV-SOURCE-REF
           MOVE 'PO'          TO MV-STATUS
           MOVE RX-RUN-ID     TO MV-RUN-ID
           WRITE MOVE-OUT FROM CSH-MOVE-REC
           ADD 1 TO WS-MV-CNT
           ADD MV-AMOUNT TO WS-MV-HASH.
      *> RULE CPA-BR-050 PAY-DATE GL: DTC CASH, CLIENT CREDIT, WHT
       3000-GL-REQUEST.
           MOVE SPACES TO GLX-POST-REQ
           INITIALIZE GP-AMOUNTS
           MOVE 'PR'          TO GP-REC-TYPE
           MOVE 'CPA'         TO GP-SOURCE-APP
           MOVE 'CPADIVPY'    TO GP-EVENT
           MOVE 'ZZ'          TO GP-PRODUCT
           MOVE ' '           TO GP-CAPACITY
           MOVE '000000'      TO GP-COST-CTR
           MOVE EV-EVENT-ID   TO GP-TRADE-ID
           MOVE EV-SECURITY-ID TO GP-SOURCE-REF
           MOVE RX-BUS-DATE   TO GP-BUS-DATE
           MOVE EV-PAY-DATE   TO GP-ORIG-DATE
           MOVE RX-RUN-ID     TO GP-RUN-ID
           MOVE 'N'           TO GP-REVERSAL-IND
           MOVE WS-RUN-GROSS  TO GP-AMT-PRINCIPAL
           MOVE WS-RUN-NET    TO GP-AMT-NET
           MOVE WS-RUN-WHT    TO GP-AMT-ALT
           PERFORM 9510-WRITE-POST.
       8100-HEADERS.
           PERFORM 9520-POST-HEADER
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       8200-TRAILERS.
           PERFORM 9530-POST-TRAILER
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'MOVES'       TO FH-CTL-FILE-ID
           MOVE WS-MV-CNT     TO FH-CTL-COUNT
           MOVE WS-MV-HASH    TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO MOVE-OUT
           WRITE MOVE-OUT.
       COPY WCPOSTP.
       COPY WCPSTD.
