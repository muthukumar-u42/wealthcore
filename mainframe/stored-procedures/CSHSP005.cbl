      *================================================================*
      * CSHSP005 - WIRE APPROVAL (CHECKER) STORED PROCEDURE            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : TREASURY OPS APPROVAL QUEUE (CS01).                   *
      * IN  : WIRE ID (FROM CSHSP003), CHECKER USER ID, CALL-BACK DONE *
      * OUT : NEW STATUS (AWAIT2 / APPROVED).                          *
      * CSH-BR-031 MAKER-CHECKER (GS-31):                              *
      *   1404 WIRE NOT FOUND; 1409 WIRE NOT AWAITING APPROVAL;        *
      *   1030 CHECKER = MAKER (OR SECOND CHECKER = FIRST CHECKER);    *
      *   1033 CALL-BACK REQUIRED BUT NOT CONFIRMED.                   *
      *   ONE CHECKER: PENDING -> APPROVED.                            *
      *   TWO CHECKERS (> 1,000,000): PENDING -> AWAIT2 -> APPROVED,   *
      *   THE SECOND BEING A TREASURY OPS MANAGER (ROLE IS ENFORCED BY *
      *   THE API GATEWAY ENTITLEMENT, NOT HERE).                      *
      * OPTIMISTIC UPDATE ON THE PRIOR STATUS (CONCURRENT CHECKERS GET *
      * 1409). A REPEAT CALL BY THE CHECKER WHO GAVE THE FINAL         *
      * APPROVAL RETURNS 0000 (REPLAY). COMMITS LOCALLY.               *
      * RULES  : CSH-BR-031, WC-SP-002/004                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP005.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-WIRE                    PIC X(20).
       01  WS-H-MAKER                   PIC X(40).
       01  WS-H-CHK1                    PIC X(40).
       01  WS-H-CHK2                    PIC X(40).
       01  WS-H-STATUS                  PIC X(8).
       01  WS-H-NEWST                   PIC X(8).
       01  WS-H-CBREQ                   PIC X(1).
       01  WS-H-CBDONE                  PIC X(1).
       01  WS-H-NCHK                    PIC X(1).
       01  WS-H-USER                    PIC X(40).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-WIRE-ID                    PIC X(20).
       01  P-CHECKER                    PIC X(8).
       01  P-CALLBACK-DONE              PIC X(1).
       01  P-STATUS                     PIC X(8).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-WIRE-ID
               P-CHECKER P-CALLBACK-DONE P-STATUS
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-STATUS P-RESULT-MSG
           MOVE '0000' TO P-RESULT-CODE
           IF P-CHECKER = SPACES
               MOVE '1400' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 CHECKER USER ID REQUIRED'
                 TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-READ-WIRE
           IF P-RESULT-CODE = '0000' AND P-STATUS = SPACES
               PERFORM 3000-APPROVE
           END-IF
           IF P-RESULT-CODE = '0000'
               EXEC SQL COMMIT END-EXEC
           ELSE
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           GOBACK.
       2000-READ-WIRE.
           MOVE P-WIRE-ID TO WS-H-WIRE
           EXEC SQL
               SELECT COALESCE(MAKER, ' '), COALESCE(CHECKER, ' '),
                      COALESCE(CHECKER2, ' '), COALESCE(STATUS, ' '),
                      COALESCE(CALLBACK_REQ, 'Y'),
                      COALESCE(CHECKERS_REQ, '1')
                 INTO :WS-H-MAKER, :WS-H-CHK1, :WS-H-CHK2,
                      :WS-H-STATUS, :WS-H-CBREQ, :WS-H-NCHK
                 FROM WCL_CSH.CSH_WIRE_REQ
                WHERE WIRE_REQ_ID = :WS-H-WIRE
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' NOT FOUND'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE P-CHECKER TO WS-H-USER
           IF WS-H-STATUS = 'APPROVED'
               IF WS-H-USER = WS-H-CHK2
                  OR (WS-H-NCHK = '1' AND WS-H-USER = WS-H-CHK1)
                   MOVE 'APPROVED' TO P-STATUS
                   STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' ALREADY APPROVED '
                          '(REPLAY)' DELIMITED BY SIZE
                       INTO P-RESULT-MSG
               ELSE
                   MOVE '1409' TO P-RESULT-CODE
                   STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' ALREADY APPROVED'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               END-IF
               EXIT PARAGRAPH
           END-IF
           IF WS-H-STATUS NOT = 'PENDING' AND NOT = 'AWAIT2'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' NOT AWAITING APPROVAL ('
                      WS-H-STATUS ')' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
           END-IF.
      *> RULE CSH-BR-031 MAKER-CHECKER, CALL-BACK, SECOND CHECKER
       3000-APPROVE.
           IF WS-H-USER = WS-H-MAKER
               MOVE '1030' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 MAKER CANNOT APPROVE OWN WIRE'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-STATUS = 'AWAIT2' AND WS-H-USER = WS-H-CHK1
               MOVE '1030' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 SECOND CHECKER MUST DIFFER FROM FIRST'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-CBREQ = 'Y' AND P-CALLBACK-DONE NOT = 'Y'
               MOVE '1033' TO P-RESULT-CODE
               MOVE 'CSH-BR-031 CALL-BACK CONFIRMATION REQUIRED'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-H-STATUS = 'PENDING' AND WS-H-NCHK = '2'
               MOVE 'AWAIT2' TO WS-H-NEWST
               EXEC SQL
                   UPDATE WCL_CSH.CSH_WIRE_REQ
                      SET CHECKER = TRIM(:WS-H-USER),
                          CALLBACK_DONE = :WS-H-CBREQ,
                          STATUS = :WS-H-NEWST,
                          UPD_TS = CURRENT_TIMESTAMP,
                          UPD_SEQ = UPD_SEQ + 1
                    WHERE WIRE_REQ_ID = :WS-H-WIRE
                      AND STATUS = :WS-H-STATUS
               END-EXEC
           ELSE
               MOVE 'APPROVED' TO WS-H-NEWST
               IF WS-H-STATUS = 'PENDING'
                   EXEC SQL
                       UPDATE WCL_CSH.CSH_WIRE_REQ
                          SET CHECKER = TRIM(:WS-H-USER),
                              CALLBACK_DONE = :WS-H-CBREQ,
                              STATUS = :WS-H-NEWST,
                              APPROVED_TS = CURRENT_TIMESTAMP,
                              UPD_TS = CURRENT_TIMESTAMP,
                              UPD_SEQ = UPD_SEQ + 1
                        WHERE WIRE_REQ_ID = :WS-H-WIRE
                          AND STATUS = :WS-H-STATUS
                   END-EXEC
               ELSE
                   EXEC SQL
                       UPDATE WCL_CSH.CSH_WIRE_REQ
                          SET CHECKER2 = TRIM(:WS-H-USER),
                              STATUS = :WS-H-NEWST,
                              APPROVED_TS = CURRENT_TIMESTAMP,
                              UPD_TS = CURRENT_TIMESTAMP,
                              UPD_SEQ = UPD_SEQ + 1
                        WHERE WIRE_REQ_ID = :WS-H-WIRE
                          AND STATUS = :WS-H-STATUS
                   END-EXEC
               END-IF
           END-IF
           IF SQLCODE = 100
               MOVE '1409' TO P-RESULT-CODE
               STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' CHANGED BY ANOTHER CHECKER'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-NEWST TO P-STATUS
           IF WS-H-NEWST = 'AWAIT2'
               STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' FIRST APPROVAL RECORDED; '
                      'SECOND CHECKER REQUIRED' DELIMITED BY SIZE
                   INTO P-RESULT-MSG
           ELSE
               STRING 'WIRE ' DELIMITED BY SIZE
                   P-WIRE-ID DELIMITED BY SPACE
                   ' APPROVED FOR RELEASE'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
