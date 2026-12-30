      *================================================================*
      * ADVB7100 - PAYOUT FILE TO PAYROLL (SIMULATED)                  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVPAYF STEP PF010, DAILY AFTER JADVPAYC.                 *
      * WRITES THE SIMULATED PAYROLL FILE FROM THE STORED PAYOUT OF    *
      * THE PRIOR COMPENSATION MONTH (JADVPAYC / ADVR7200, SUNSET      *
      * SPLIT ADVB5300). BEFORE BD+3 THAT PAYOUT DOES NOT EXIST YET,   *
      * SO THE FILE IS A FRAMED HEADER AND TRAILER ONLY.               *
      * ONE PF RECORD PER PAYOUT: BRANCH FROM THE ADVISOR MASTER,      *
      * NET, DEFERRED, RECEIVABLE, SUNSET ADJUSTMENT, AND NOTE         *
      * FORGIVENESS WHOSE LAST FORGIVEN PERIOD IS THE COMP MONTH.      *
      * TAXABLE = NET + DEFERRED + NOTE FORGIVEN.                      *
      * THE STORED PAYOUT IS NOT UPDATED.                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB7100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAYO-FILE    ASSIGN TO PAYOUT
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS POF-KEY FILE STATUS IS WS-FS-PO.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT NOTE-FILE    ASSIGN TO ADVNOTE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS NTF-KEY FILE STATUS IS WS-FS-NT.
           SELECT RAW-FILE     ASSIGN TO PFRAW
               ORGANIZATION IS SEQUENTIAL.
           SELECT CUR-FILE     ASSIGN TO PAYFCUR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  PAYO-FILE.
       01  POF-REC.
           05  POF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  NOTE-FILE.
       01  NTF-REC.
           05  NTF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  RAW-FILE RECORDING MODE F.
       01  RAW-OUT                      PIC X(160).
       FD  CUR-FILE RECORDING MODE F.
       01  CUR-OUT                      PIC X(160).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCTRDREC.
       COPY ADVCPAYO.
       COPY ADVCADVM.
       COPY ADVCNOTE.
       COPY ADVCPAYF.
       01  WS-FS-PO                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-FS-NT                     PIC X(2).
       01  WS-PO-EOF                    PIC X(1) VALUE 'N'.
       01  WS-NT-EOF                    PIC X(1) VALUE 'N'.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-YYYY                      PIC 9(4).
       01  WS-MM                        PIC 9(2).
       01  WS-NOTE-FORG                 PIC S9(9)V99 COMP-3.
       01  WS-INST                      PIC S9(9)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(13)9.99.
       01  WS-C-PAY                     PIC 9(7) VALUE 0.
       01  WS-T-NET                     PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-T-TAX                     PIC S9(15)V99 COMP-3 VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB7100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT PAYO-FILE ADVM-FILE NOTE-FILE
           OPEN OUTPUT RAW-FILE CUR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PO NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON PAYOUT/ADVMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE RX-BUS-DATE(1:4) TO WS-YYYY
           MOVE RX-BUS-DATE(5:2) TO WS-MM
           IF WS-MM = 1
               SUBTRACT 1 FROM WS-YYYY
               MOVE 12 TO WS-MM
           ELSE
               SUBTRACT 1 FROM WS-MM
           END-IF
           COMPUTE WS-PERIOD = WS-YYYY * 100 + WS-MM
           PERFORM 8100-HEADER
           PERFORM UNTIL WS-PO-EOF = 'Y'
               READ PAYO-FILE INTO ADV-PAYOUT-REC
                   AT END MOVE 'Y' TO WS-PO-EOF
               END-READ
               IF WS-PO-EOF NOT = 'Y'
                  AND PO-PERIOD = WS-PERIOD
                   ADD 1 TO WS-READ-CNT
                   PERFORM 2000-ONE-PAYOUT
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           DISPLAY 'ADVB7100 PAYROLL FILE ' RX-BUS-DATE
                   ' PERIOD ' WS-PERIOD
                   ' PAYOUTS ' WS-C-PAY
           MOVE WS-T-NET TO WS-ED-AMT
           DISPLAY 'ADVB7100 NET PAY ' WS-ED-AMT
           CLOSE PAYO-FILE ADVM-FILE NOTE-FILE
                 RAW-FILE CUR-FILE REJECT-FILE AUDHIST-FILE
           MOVE WS-T-NET TO WS-CTL-AMOUNT
           PERFORM 9800-RUN-TERM
           GOBACK.
       2000-ONE-PAYOUT.
           INITIALIZE ADV-PAYFILE-REC
           MOVE 'PF' TO PF-REC-TYPE
           MOVE PO-ADVISOR-ID TO PF-ADVISOR-ID
           MOVE PO-PERIOD TO PF-PERIOD
           MOVE PO-PAY-DATE TO PF-PAY-DATE
           MOVE PO-NET TO PF-NET
           MOVE PO-DEFERRED TO PF-DEFERRED
           MOVE PO-RECEIVABLE TO PF-RECEIVABLE
           MOVE PO-SUNSET-ADJ TO PF-SUNSET-ADJ
           MOVE RX-BUS-DATE TO PF-BUS-DATE
           MOVE RX-RUN-ID TO PF-RUN-ID
           MOVE 'PAY' TO PF-STATUS
           MOVE '1' TO PF-SORT-SEQ
           MOVE PO-ADVISOR-ID TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY MOVE SPACES TO PF-BRANCH
               NOT INVALID KEY MOVE AM-BRANCH TO PF-BRANCH
           END-READ
           PERFORM 3000-NOTE-FORGIVEN
           MOVE WS-NOTE-FORG TO PF-NOTE-FORG
           COMPUTE PF-TAXABLE = PO-NET + PO-DEFERRED + WS-NOTE-FORG
           WRITE RAW-OUT FROM ADV-PAYFILE-REC
           WRITE CUR-OUT FROM ADV-PAYFILE-REC
           ADD 1 TO WS-WRITE-CNT
           ADD 1 TO WS-C-PAY
           ADD PO-NET TO WS-T-NET
           ADD PF-TAXABLE TO WS-T-TAX.
       3000-NOTE-FORGIVEN.
           MOVE 0 TO WS-NOTE-FORG
           IF WS-FS-NT NOT = '00' AND WS-FS-NT NOT = '97'
               EXIT PARAGRAPH
           END-IF
           MOVE LOW-VALUES TO NTF-KEY
           START NOTE-FILE KEY NOT < NTF-KEY
               INVALID KEY EXIT PARAGRAPH
           END-START
           MOVE 'N' TO WS-NT-EOF
           PERFORM UNTIL WS-NT-EOF = 'Y'
               READ NOTE-FILE NEXT INTO ADV-NOTE-REC
                   AT END MOVE 'Y' TO WS-NT-EOF
               END-READ
               IF WS-NT-EOF NOT = 'Y'
                  AND NT-ADVISOR-ID = PO-ADVISOR-ID
                  AND NT-LAST-PERIOD = WS-PERIOD
                  AND NT-STATUS NOT = 'T'
                  AND NT-TERM-MONTHS > 0
                   COMPUTE WS-INST ROUNDED =
                       NT-PRINCIPAL / NT-TERM-MONTHS
                   IF NT-FORGIVEN-CNT >= NT-TERM-MONTHS
                       COMPUTE WS-INST = NT-PRINCIPAL
                           - (NT-TERM-MONTHS - 1) * WS-INST
                   END-IF
                   ADD WS-INST TO WS-NOTE-FORG
               END-IF
           END-PERFORM.
       8100-HEADER.
           INITIALIZE FH-CTL
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE 'PAYFILE'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:159)
           MOVE '0' TO RAW-OUT(160:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       8200-TRAILER.
           INITIALIZE FH-CTL
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE 'PAYFILE'     TO FH-CTL-FILE-ID
           MOVE RX-BUS-DATE   TO FH-CTL-BUS-DATE
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           MOVE WS-C-PAY      TO FH-CTL-COUNT
           MOVE WS-T-NET      TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE SPACES TO RAW-OUT
           MOVE WC-FILHDR-REC TO RAW-OUT(1:159)
           MOVE '4' TO RAW-OUT(160:1)
           WRITE RAW-OUT
           WRITE CUR-OUT FROM RAW-OUT.
       COPY WCPSTD.
