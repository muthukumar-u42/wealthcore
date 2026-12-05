      *================================================================*
      * ADVB5200 - FORGIVABLE NOTE AMORTISATION (RECRUITING NOTES)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JADVNOTE (MONTH-END, AFTER JADVACCR). FOR EVERY ACTIVE     *
      * NOTE ON WCL.ADV.NOTE.KSDS:                                     *
      *   ADVISOR TERMINATED (AM-TERM-DATE <= BUSINESS DATE) -> THE    *
      *   UNFORGIVEN BALANCE BECOMES AN ADVISOR RECEIVABLE, STATUS T;  *
      *   ELSE FORGIVE PRINCIPAL / TERM FOR THE COMP MONTH (THE LAST   *
      *   INSTALMENT TAKES THE ROUNDING REMAINDER), STATUS F AT ZERO.  *
      * EACH FORGIVEN AMOUNT IS TAXABLE COMP IN THAT MONTH: ONE LINE   *
      * PER NOTE ON NOTERPT (FOR PAYROLL / ADVB7100).                  *
      * RERUN-SAFE: NT-LAST-PERIOD = COMP MONTH IS NOT FORGIVEN AGAIN. *
      * ADV-EX-8: 120,000 / 60 = 2,000.00 A MONTH; LEAVES AFTER 22     *
      * MONTHS -> 76,000.00 RECEIVABLE.                                *
      * RULES : ADV-BR-051, ADV-BR-041                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB5200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT NOTE-FILE    ASSIGN TO ADVNOTE
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS NTF-KEY FILE STATUS IS WS-FS-NT.
           SELECT ADVM-FILE    ASSIGN TO ADVMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS AMF-KEY FILE STATUS IS WS-FS-AM.
           SELECT NOTERPT-FILE ASSIGN TO NOTERPT
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  NOTE-FILE.
       01  NTF-REC.
           05  NTF-KEY                  PIC X(10).
           05  FILLER                   PIC X(140).
       FD  ADVM-FILE.
       01  AMF-REC.
           05  AMF-KEY                  PIC X(8).
           05  FILLER                   PIC X(392).
       FD  NOTERPT-FILE RECORDING MODE F.
       01  NOTERPT-REC                  PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-NT                     PIC X(2).
       01  WS-FS-AM                     PIC X(2).
       01  WS-PERIOD                    PIC 9(6).
       01  WS-NOTE-EOF                  PIC X(1) VALUE 'N'.
       01  WS-INSTAL                    PIC S9(9)V99 COMP-3.
       01  WS-TOT-FORGIVEN              PIC S9(11)V99 COMP-3 VALUE 0.
       01  WS-TOT-RECV                  PIC S9(11)V99 COMP-3 VALUE 0.
       01  WS-E-AMT                     PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-AMT2                    PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-CNT                     PIC ZZ9.
       01  WS-LINE                      PIC X(133).
       COPY ADVCNOTE.
       COPY ADVCADVM.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ADVB5200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-COMP-PERIOD TO WS-PERIOD
           IF WS-PERIOD = 0
               MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           END-IF
           OPEN I-O NOTE-FILE
           OPEN INPUT ADVM-FILE
           OPEN OUTPUT NOTERPT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-NT NOT = '00' OR WS-FS-AM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON ADVNOTE/ADVMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE SPACES TO WS-LINE
           STRING '1FORGIVABLE NOTES - COMP PERIOD ' WS-PERIOD
                  '  (FORGIVEN AMOUNTS ARE TAXABLE COMP)  RUN '
                  RX-RUN-ID DELIMITED BY SIZE INTO WS-LINE
           WRITE NOTERPT-REC FROM WS-LINE
           PERFORM UNTIL WS-NOTE-EOF = 'Y'
               READ NOTE-FILE INTO ADV-NOTE-REC
                   AT END MOVE 'Y' TO WS-NOTE-EOF
               END-READ
               IF WS-NOTE-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   IF NT-ACTIVE
                       PERFORM 1000-ONE-NOTE
                   END-IF
               END-IF
           END-PERFORM
           MOVE WS-TOT-FORGIVEN TO WS-E-AMT
           MOVE WS-TOT-RECV TO WS-E-AMT2
           MOVE SPACES TO WS-LINE
           STRING ' TOTAL FORGIVEN ' WS-E-AMT
                  '  TOTAL NEW RECEIVABLES ' WS-E-AMT2
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE NOTERPT-REC FROM WS-LINE
           DISPLAY 'ADVB5200 PERIOD ' WS-PERIOD ' FORGIVEN ' WS-E-AMT
                   ' RECEIVABLES ' WS-E-AMT2
           CLOSE NOTE-FILE ADVM-FILE NOTERPT-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE-NOTE.
           IF NT-LAST-PERIOD >= WS-PERIOD OR NT-START-PERIOD > WS-PERIOD
               EXIT PARAGRAPH
           END-IF
           IF NT-TERM-MONTHS = 0
               MOVE 'ADV-BR-051' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE NT-NOTE-ID TO ER-RECORD-KEY
               MOVE 'NT-TERM-MONTHS' TO ER-FIELD-NAME
               MOVE 'NOTE HAS NO TERM - NOT AMORTISED' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           MOVE NT-ADVISOR-ID TO AMF-KEY
           READ ADVM-FILE INTO ADV-ADVISOR-REC
               INVALID KEY
                   MOVE 'ADV-BR-001' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE NT-NOTE-ID TO ER-RECORD-KEY
                   MOVE 'NT-ADVISOR-ID' TO ER-FIELD-NAME
                   MOVE NT-ADVISOR-ID TO ER-FIELD-VALUE
                   MOVE 'NOTE ADVISOR NOT ON ADVMAST' TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
      *> RULE ADV-BR-051 TERMINATION: THE UNFORGIVEN BALANCE IS DUE
      *> RULE ADV-BR-041 IT BECOMES AN ADVISOR RECEIVABLE (GL 1270-00)
           IF AM-TERM-DATE > 0 AND AM-TERM-DATE <= RX-BUS-DATE
               MOVE NT-BALANCE TO NT-RECEIVABLE
               MOVE 0 TO NT-BALANCE
               MOVE AM-TERM-DATE TO NT-TERM-DATE
               MOVE 'T' TO NT-STATUS
               MOVE WS-PERIOD TO NT-LAST-PERIOD
               ADD NT-RECEIVABLE TO WS-TOT-RECV
               MOVE NT-RECEIVABLE TO WS-E-AMT
               MOVE NT-FORGIVEN-CNT TO WS-E-CNT
               MOVE SPACES TO WS-LINE
               STRING ' ' NT-NOTE-ID ' ' NT-ADVISOR-ID
                      ' TERMINATED ' AM-TERM-DATE ' AFTER ' WS-E-CNT
                      ' INSTALMENTS - RECEIVABLE ' WS-E-AMT
                      DELIMITED BY SIZE INTO WS-LINE
               WRITE NOTERPT-REC FROM WS-LINE
               DISPLAY 'ADVB5200 ' NT-NOTE-ID ' ' NT-ADVISOR-ID
                       ' TERMINATED RECEIVABLE ' WS-E-AMT
               PERFORM 2000-SAVE
               EXIT PARAGRAPH
           END-IF
      *> RULE ADV-BR-051 EQUAL MONTHLY PARTS, LAST ONE TAKES THE REST
           IF NT-FORGIVEN-CNT + 1 >= NT-TERM-MONTHS
               MOVE NT-BALANCE TO WS-INSTAL
           ELSE
               COMPUTE WS-INSTAL ROUNDED =
                   NT-PRINCIPAL / NT-TERM-MONTHS
               IF WS-INSTAL > NT-BALANCE
                   MOVE NT-BALANCE TO WS-INSTAL
               END-IF
           END-IF
           ADD 1 TO NT-FORGIVEN-CNT
           ADD WS-INSTAL TO NT-FORGIVEN-AMT
           SUBTRACT WS-INSTAL FROM NT-BALANCE
           MOVE WS-PERIOD TO NT-LAST-PERIOD
           IF NT-BALANCE = 0
               MOVE 'F' TO NT-STATUS
           END-IF
           ADD WS-INSTAL TO WS-TOT-FORGIVEN WS-CTL-AMOUNT
           MOVE WS-INSTAL TO WS-E-AMT
           MOVE NT-BALANCE TO WS-E-AMT2
           MOVE NT-FORGIVEN-CNT TO WS-E-CNT
           MOVE SPACES TO WS-LINE
           STRING ' ' NT-NOTE-ID ' ' NT-ADVISOR-ID ' INSTALMENT '
                  WS-E-CNT ' FORGIVEN ' WS-E-AMT ' BALANCE ' WS-E-AMT2
                  ' STATUS ' NT-STATUS
                  DELIMITED BY SIZE INTO WS-LINE
           WRITE NOTERPT-REC FROM WS-LINE
           DISPLAY 'ADVB5200 ' NT-NOTE-ID ' ' NT-ADVISOR-ID
                   ' FORGIVEN ' WS-E-AMT ' BALANCE ' WS-E-AMT2
           PERFORM 2000-SAVE.
       2000-SAVE.
           MOVE RX-RUN-ID TO NT-RUN-ID
           REWRITE NTF-REC FROM ADV-NOTE-REC
           IF WS-FS-NT NOT = '00'
               MOVE 'U0104' TO RX-ABEND-CODE
               MOVE 'NOTE KSDS REWRITE FAILED' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           ADD 1 TO WS-WRITE-CNT.
       COPY WCPSTD.
