      *================================================================*
      * CSHSP002 - AVAILABLE TO WITHDRAW STORED PROCEDURE              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : MONEY-MOVEMENT REQUEST UI, BEFORE CSHSP003 (WIRE      *
      * MAKER) AND THE ACH / CHECK REQUESTS.                           *
      * IN  : ACCOUNT, REQUESTED AMOUNT (0 = INQUIRY ONLY).            *
      * OUT : AVAILABLE TO WITHDRAW, BLOCKED Y/N, BLOCK REASON.        *
      * AVAILABLE = CASH AVAILABLE (CSH-BR-001). MARGIN ACCOUNTS WILL  *
      * ALSO BE CAPPED BY THE RSK EXCESS-BASED WITHDRAWAL (RSKSP002)   *
      * ONCE RSK IS BUILT; UNTIL THEN THE CASH FIGURE APPLIES.         *
      * A NON-OPEN ACCOUNT STATUS BLOCKS ALL WITHDRAWALS (ERRATA E-10: *
      * CLI_RESTRICTION HAS NO ACCOUNT KEY, SO RST-CIP/OFAC/LEGAL ARE  *
      * CARRIED BY THE ACCOUNT STATUS ON THE DB2 SIDE).                *
      * READ ONLY. RESULT : 0000 WITHIN AVAILABLE; 1404 ACCOUNT NOT    *
      * FOUND; 1422 AMOUNT ABOVE AVAILABLE; 1423 ACCOUNT RESTRICTED;   *
      * 1400 NEGATIVE AMOUNT; 8XXX TECHNICAL.                          *
      * RULES  : CSH-BR-001, CSH-BR-030, WC-SP-002                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP002.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> HOST VARIABLES FOR CSHPSBAL (INLINE: GIXPP MIS-MAPS LINES WHEN
      *> A SECOND HOST-VARIABLE COPYBOOK IS INCLUDED IN WORKING-STORAGE)
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-ACCT-STATUS             PIC X(10).
       01  WS-H-ACCT-TYPE               PIC X(2).
       01  WS-H-BUS-DATE                PIC X(10).
       01  WS-H-CASH                    PIC S9(13)V99 COMP-3.
       01  WS-H-SWEEP                   PIC S9(13)V99 COMP-3.
       01  WS-H-MARGIN                  PIC S9(13)V99 COMP-3.
       01  WS-H-SHORT                   PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-CR                 PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-DR                 PIC S9(13)V99 COMP-3.
       01  WS-AVAILABLE                 PIC S9(13)V99 COMP-3.
       01  WS-FOUND                     PIC X(1).
       01  WS-ED-AMT                    PIC -(12)9.99.
       01  WS-ED-REQ                    PIC -(12)9.99.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-AMOUNT                     PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-AVAILABLE                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-BLOCKED                    PIC X(1).
       01  P-BLOCK-REASON               PIC X(40).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-AMOUNT
               P-AVAILABLE P-BLOCKED P-BLOCK-REASON P-RESULT-CODE
               P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-BLOCK-REASON
           MOVE 'N' TO P-BLOCKED
           MOVE 0 TO P-AVAILABLE
           MOVE '0000' TO P-RESULT-CODE
           IF P-AMOUNT < 0
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-030 WITHDRAWAL AMOUNT MAY NOT BE NEGATIVE'
                 TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           MOVE SPACES       TO WS-H-ASOF
           PERFORM 2000-READ-BALANCE
           IF WS-FOUND = 'Y'
               PERFORM 3000-WITHDRAWAL-LIMIT
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
      *> RULE CSH-BR-030 WITHDRAWALS <= AVAILABLE; RESTRICTIONS BLOCK
       3000-WITHDRAWAL-LIMIT.
           IF WS-H-ACCT-STATUS NOT = 'OPEN'
               MOVE 'Y' TO P-BLOCKED
               MOVE 0   TO P-AVAILABLE
               STRING 'ACCOUNT STATUS ' WS-H-ACCT-STATUS
                   DELIMITED BY SIZE INTO P-BLOCK-REASON
               MOVE '1423' TO P-RESULT-CODE
               STRING 'CSH-BR-030 WITHDRAWALS BLOCKED: '
                      P-BLOCK-REASON DELIMITED BY SIZE
                   INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-AVAILABLE TO P-AVAILABLE
           MOVE WS-AVAILABLE TO WS-ED-AMT
           IF P-AMOUNT > WS-AVAILABLE
               MOVE P-AMOUNT TO WS-ED-REQ
               MOVE '1422' TO P-RESULT-CODE
               STRING 'CSH-BR-030 REQUESTED ' WS-ED-REQ
                      ' EXCEEDS AVAILABLE ' WS-ED-AMT
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'ACCOUNT ' P-ACCOUNT-NO ' AVAILABLE TO WITHDRAW '
                      WS-ED-AMT DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       COPY WCSPPROC.
       COPY CSHPSBAL.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
