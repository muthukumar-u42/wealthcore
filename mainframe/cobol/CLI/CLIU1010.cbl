      *================================================================*
      * PROGRAM : CLIU1010                                             *
      * TITLE   : ACCOUNT STATUS, RESTRICTION AND AML SCREEN SERVICE    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CLI OWNS THE ACCOUNT MASTER (WCx.CLI.ACCTMAST.KSDS, DD CLIACCT).*
      * ORD CALLS THIS SERVICE FOR EVERY ORDER (BATCH, CICS, ORDSP001). *
      * RETURNS THE ACCOUNT IMAGE, THE AML RESULT FOR THE TRADE RECORD  *
      * AND A REJECT RULE ID WHEN THE SIDE IS BLOCKED.                  *
      * RULES: CLI-BR-030, ORD-BR-010, ORD-BR-015, CLI-BR-040 (AML)     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIU1010.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACCT-FREC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-BUY-SIDE                  PIC X(1).
       COPY CLICACCT.
       LINKAGE SECTION.
       COPY CLICVLNK.
       PROCEDURE DIVISION USING CLI-VALID-PARMS.
       0000-MAIN.
           MOVE '00' TO CV-RESULT
           MOVE SPACES TO CV-RULE-ID CV-MESSAGE
           MOVE 'CL' TO CV-AML-RESULT
           IF WS-OPEN = 'N'
               OPEN INPUT ACCT-FILE
               MOVE 'Y' TO WS-OPEN
           END-IF
           MOVE CV-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY
                   MOVE '23' TO CV-RESULT
                   MOVE 'ORD-BR-010' TO CV-RULE-ID
                   MOVE 'ACCOUNT NOT ON CLI MASTER' TO CV-MESSAGE
                   GOBACK
           END-READ
           MOVE CLI-ACCOUNT-REC TO CV-ACCOUNT-DATA
           IF CV-SIDE = 'B ' OR CV-SIDE = 'BC'
               MOVE 'Y' TO WS-BUY-SIDE
           ELSE
               MOVE 'N' TO WS-BUY-SIDE
           END-IF
           PERFORM 1000-AML-SCREEN
           PERFORM 2000-STATUS
           IF CV-OK
               PERFORM 3000-RESTRICTIONS
           END-IF
           GOBACK.
      *> RULE CLI-BR-040 AML RESULT: TRUE WATCH-LIST MATCH = BL BLOCKED,
      *> HIGH RISK RATING = RV REVIEW, OTHERWISE CL CLEAR
       1000-AML-SCREEN.
           EVALUATE TRUE
               WHEN AC-WATCH-TRUE-MATCH
                   MOVE 'BL' TO CV-AML-RESULT
               WHEN AC-AML-RATING = 'HIGH'
                   MOVE 'RV' TO CV-AML-RESULT
               WHEN OTHER
                   MOVE 'CL' TO CV-AML-RESULT
           END-EVALUATE.
      *> RULE ORD-BR-010 ACCOUNT MUST BE OPEN
       2000-STATUS.
           IF NOT AC-OPEN
               MOVE '10' TO CV-RESULT
               MOVE 'ORD-BR-010' TO CV-RULE-ID
               STRING 'ACCOUNT STATUS ' AC-STATUS
                      DELIMITED BY SIZE INTO CV-MESSAGE
           END-IF.
      *> RULE CLI-BR-030 RESTRICTIONS BLOCKING THE SIDE
      *> RULE ORD-BR-015 RST-KYC BLOCKS BUYS, SELLS ALLOWED
       3000-RESTRICTIONS.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 5
               IF AC-RST-CODE(WS-I) NOT = SPACES AND
                  (AC-RST-EXPIRY(WS-I) = 0 OR
                   AC-RST-EXPIRY(WS-I) >= CV-AS-OF-DATE)
                   EVALUATE AC-RST-CODE(WS-I)
                       WHEN 'RST-OFAC'
                       WHEN 'RST-LEGL'
                       WHEN 'RST-FRZE'
                           MOVE '10' TO CV-RESULT
                           MOVE 'ORD-BR-010' TO CV-RULE-ID
                       WHEN 'RST-KYC '
                           IF WS-BUY-SIDE = 'Y'
                               MOVE '10' TO CV-RESULT
                               MOVE 'ORD-BR-015' TO CV-RULE-ID
                           END-IF
                       WHEN OTHER
                           CONTINUE
                   END-EVALUATE
                   IF CV-REJECT
                       STRING 'RESTRICTION ' AC-RST-CODE(WS-I)
                              ' BLOCKS SIDE ' CV-SIDE
                              DELIMITED BY SIZE INTO CV-MESSAGE
                       MOVE 6 TO WS-I
                   END-IF
               END-IF
           END-PERFORM
           IF CV-AML-RESULT = 'BL' AND CV-OK
               MOVE '10' TO CV-RESULT
               MOVE 'ORD-BR-010' TO CV-RULE-ID
               MOVE 'AML BLOCKED - WATCH LIST TRUE MATCH' TO CV-MESSAGE
           END-IF.
