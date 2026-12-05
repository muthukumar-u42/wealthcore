      *================================================================*
      * STLB1100 - SETTLEMENT INSTRUCTION BUILDER                      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLINST STEP ST010 (STL-EOD, AFTER TRD-EOD). FOR EVERY     *
      * BOOKED/CONFIRMED STREET TRADE WITHOUT AN INSTRUCTION: SETTLE    *
      * DATE, SETTLEMENT METHOD (CNS / DVP / FED), SSI, DTC PARTICIPANT,*
      * CONTRA, INSTRUCTION ID; STL SECTION FILLED, STL STATUS PE,      *
      * STAMP STL IS. INSTRUCTIONS ARE ALSO WRITTEN TO INSTR(+1).       *
      * I-O: TRDMAST  READ: REFSEC, CLIACCT, REFCAL                    *
      * RULES : STL-BR-001, STL-BR-003, STL-BR-010, STL-BR-012         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLB1100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT SEC-FILE     ASSIGN TO REFSEC
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS SECF-KEY FILE STATUS IS WS-FS-SEC.
           SELECT ACCT-FILE    ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT INSTR-FILE   ASSIGN TO INSTR
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  TRDMAST-FILE.
       01  TMF-REC.
           05  FILLER                   PIC X(5).
           05  TMF-KEY                  PIC X(20).
           05  FILLER                   PIC X(2975).
       FD  SEC-FILE.
       01  SECF-REC.
           05  SECF-KEY                 PIC X(12).
           05  FILLER                   PIC X(1188).
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  INSTR-FILE RECORDING MODE F.
       01  INSTR-REC                    PIC X(3000).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-SEC                    PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-OUT-CNT                   PIC 9(9) VALUE 0.
       01  WS-OUT-HASH                  PIC S9(15)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       COPY REFCSECM.
       COPY CLICACCT.
       COPY WCCALLNK.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLB1100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT SEC-FILE ACCT-FILE
           OPEN I-O TRDMAST-FILE
           OPEN OUTPUT INSTR-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-SEC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST OR REFSEC'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'INSTR' TO FH-CTL-FILE-ID
           PERFORM 8100-HEADER
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO TMF-KEY
           START TRDMAST-FILE KEY IS NOT LESS THAN TMF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ TRDMAST-FILE NEXT RECORD INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N'
                   ADD 1 TO WS-READ-CNT
                   IF TR-SETTLE-DATE = 0 AND TR-REVERSAL-IND NOT = 'C'
      *               BOOKED = NET AMOUNT SET AND NOT IN A TRD TRANSIENT/CX
      *               STATE (OTHER APPS' STAMPS MAY FOLLOW BK, E.G. GLX JP)
                      AND TR-NET-AMOUNT NOT = 0
                      AND TR-CURR-STATUS NOT = 'FL'
                      AND TR-CURR-STATUS NOT = 'CX'
                      AND TR-TRADE-DATE <= RX-BUS-DATE
                       PERFORM 2000-INSTRUCT
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 8200-TRAILER
           CLOSE TRDMAST-FILE SEC-FILE ACCT-FILE INSTR-FILE
                 REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       2000-INSTRUCT.
           MOVE TR-SECURITY-ID TO SECF-KEY
           READ SEC-FILE INTO REF-SECMAST-REC
               INVALID KEY
                   MOVE 'STL-BR-010' TO ER-RULE-ID
                   MOVE 8 TO ER-SEVERITY
                   MOVE TR-TRADE-ID TO ER-RECORD-KEY
                   MOVE 'SECURITY NOT ON FILE - NO INSTRUCTION'
                     TO ER-MESSAGE
                   PERFORM 9200-WRITE-REJECT
                   EXIT PARAGRAPH
           END-READ
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY INITIALIZE CLI-ACCOUNT-REC
           END-READ
           PERFORM 2100-SETTLE-DATE
           PERFORM 2200-METHOD
      *> RULE STL-BR-012 SSI: ACCOUNT-SPECIFIC ELSE FIRM DEFAULT
           IF AC-SSI-ID NOT = SPACES
               MOVE AC-SSI-ID TO TR-SSI-ID
           ELSE
               MOVE 'SSI-DEFAULT' TO TR-SSI-ID
           END-IF
           MOVE '0947' TO TR-DTC-PART
           STRING 'S' TR-TRADE-DATE(3:6) TR-TRADE-ID(13:8)
               DELIMITED BY SIZE INTO TR-STL-INSTR-ID
           MOVE 'PE' TO TR-STL-STATUS
           MOVE 0 TO TR-FAIL-AGE TR-ACT-SETTLE-DATE
           MOVE 'STL' TO SP-STAGE
           MOVE 'IS'  TO SP-NEW-STATUS
           MOVE 1 TO WS-CTL-COUNT
           MOVE TR-NET-AMOUNT TO WS-CTL-AMOUNT
           PERFORM 9100-STAMP-RECORD
           IF NOT SP-OK
               MOVE 'CTR-BR-003' TO ER-RULE-ID
               MOVE 8 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'INSTRUCTION REJECTED BY STATE TABLE' TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           REWRITE TMF-REC FROM WC-TRADE-RECORD
           WRITE INSTR-REC FROM WC-TRADE-RECORD
           ADD 1 TO WS-WRITE-CNT WS-OUT-CNT
           ADD TR-NET-AMOUNT TO WS-OUT-HASH
           DISPLAY 'STLB1100 ' TR-TRADE-ID ' S ' TR-SETTLE-DATE ' '
                   TR-SETTLE-METHOD ' ' TR-STL-INSTR-ID ' '
                   TR-CONTRA-ID.
      *> RULE STL-BR-001 S = T + 1 BUSINESS DAY (SECURITY CALENDAR)
      *> RULE STL-BR-003 AN AS-OF TRADE WHOSE S HAS PASSED SETTLES ON
      *> THE NEXT CYCLE AND IS FLAGGED LATE
       2100-SETTLE-DATE.
           INITIALIZE WC-CAL-PARMS
           MOVE 'ADD '        TO CL-FUNCTION
           MOVE SM-SETTLE-CAL TO CL-CALENDAR-ID
           IF CL-CALENDAR-ID = SPACES
               MOVE 'NYSE' TO CL-CALENDAR-ID
           END-IF
           MOVE TR-TRADE-DATE TO CL-DATE-IN
           MOVE 1             TO CL-DAYS
           CALL 'REFU0010' USING WC-CAL-PARMS
           MOVE CL-DATE-OUT TO TR-SETTLE-DATE
           IF TR-SETTLE-DATE <= RX-BUS-DATE
               MOVE RX-BUS-DATE TO CL-DATE-IN
               CALL 'REFU0010' USING WC-CAL-PARMS
               MOVE CL-DATE-OUT TO TR-SETTLE-DATE
               MOVE 'STL-BR-003' TO ER-RULE-ID
               MOVE 0 TO ER-SEVERITY
               MOVE TR-TRADE-ID TO ER-RECORD-KEY
               MOVE 'AS-OF TRADE - SETTLES NEXT CYCLE, FLAGGED LATE'
                 TO ER-MESSAGE
               PERFORM 9200-WRITE-REJECT
           END-IF.
      *> RULE STL-BR-010 CNS FOR DTC/CNS-ELIGIBLE EQUITIES AND ETFS,
      *> FED FOR TREASURIES, BOOK FOR HOUSE/ERROR, ELSE DTC DVP/RVP
       2200-METHOD.
           EVALUATE TRUE
               WHEN TR-ASSET-CLASS = 'TS'
                   MOVE 'FED ' TO TR-SETTLE-METHOD
                   MOVE 'FEDWIRE ' TO TR-CONTRA-ID
               WHEN (TR-ASSET-CLASS = 'EQ' OR TR-ASSET-CLASS = 'ET')
                    AND SM-DTC-ELIGIBLE = 'Y' AND SM-CNS-ELIGIBLE = 'Y'
                   MOVE 'CNS ' TO TR-SETTLE-METHOD
                   MOVE 'NSCC    ' TO TR-CONTRA-ID
               WHEN OTHER
                   IF TR-SIDE = 'B ' OR TR-SIDE = 'BC'
                       MOVE 'RVP ' TO TR-SETTLE-METHOD
                   ELSE
                       MOVE 'DVP ' TO TR-SETTLE-METHOD
                   END-IF
                   MOVE 'DTCC    ' TO TR-CONTRA-ID
           END-EVALUATE
           IF TR-SETTLE-METHOD = 'RVP ' OR TR-SETTLE-METHOD = 'DVP '
               MOVE 'DVP ' TO TR-SETTLE-METHOD
           END-IF.
       8100-HEADER.
           MOVE 'HDR '        TO FH-CTL-FUNCTION
           MOVE RX-RUN-ID     TO FH-CTL-RUN-ID
           MOVE RX-JOB-NAME   TO FH-CTL-JOB
           MOVE RX-TIMESTAMP  TO FH-CTL-TIMESTAMP
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO INSTR-REC
           WRITE INSTR-REC.
       8200-TRAILER.
           MOVE 'TRL '        TO FH-CTL-FUNCTION
           MOVE WS-OUT-CNT    TO FH-CTL-COUNT
           MOVE WS-OUT-HASH   TO FH-CTL-HASH
           MOVE 0             TO FH-CTL-KEY-HASH
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO INSTR-REC
           WRITE INSTR-REC
           MOVE WS-OUT-CNT  TO WS-CTL-COUNT
           MOVE WS-OUT-HASH TO WS-CTL-AMOUNT.
       COPY WCPSTD.
