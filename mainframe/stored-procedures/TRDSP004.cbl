      *================================================================*
      * TRDSP004 - TRADE CANCEL REQUEST APPROVE / REJECT (CHECKER TR07)*
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : TRADE SUPPORT SUPERVISOR (TR07 ONLINE / WC-SP-TRD).   *
      * IN  : REQUEST ID, CANCEL REQUEST ID, DECISION A APPROVE /      *
      *       R REJECT, CHECKER USER + ROLE, DECISION TEXT (REQUIRED   *
      *       ON REJECT).                                              *
      * OUT : NEW REQUEST STATUS (AP / RJ), TRADE ID.                  *
      * SEGREGATION OF DUTIES (CTR-BR-020, GS-27): CHECKER ROLE        *
      * TRD-SUP AND CHECKER NOT THE MAKER. ONLY PENDING (PE) REQUESTS  *
      * ARE DECIDED; THE UPDATE IS GUARDED ON STATUS = PE SO TWO       *
      * CHECKERS CANNOT BOTH DECIDE. APPROVED REQUESTS ARE LANDED AS   *
      * CXLREQ AND APPLIED BY TRDB6100 (WHICH RE-CHECKS THE ROLES).    *
      * IDEMPOTENT ON THE REQUEST ID (TRD_SP_REQUEST_LOG, WC-SP-004).  *
      * RESULT : 0000 DECIDED; 1001 BAD INPUT; 1403 ROLE / SAME USER;  *
      *          1404 NOT FOUND; 1409 NOT PENDING; 8XXX TECHNICAL.     *
      * RULES  : CTR-BR-020, WC-SP-002, WC-SP-004                      *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. TRDSP004.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-REQ                     PIC X(36).
       01  WS-H-CXL-ID                  PIC X(20).
       01  WS-H-TRADE-ID                PIC X(20).
       01  WS-H-MAKER                   PIC X(40).
       01  WS-H-RQ-STATUS               PIC X(2).
       01  WS-H-NEW-STATUS              PIC X(2).
       01  WS-H-CHECKER                 PIC X(8).
       01  WS-H-ROLE                    PIC X(8).
       01  WS-H-TEXT                    PIC X(60).
       01  WS-H-CODE                    PIC X(4).
       01  WS-H-MSG                     PIC X(200).
       01  WS-H-SP                      PIC X(8) VALUE 'TRDSP004'.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CANCEL-REQ-ID              PIC X(16).
       01  P-DECISION                   PIC X(1).
       01  P-CHECKER                    PIC X(8).
       01  P-CHECKER-ROLE               PIC X(8).
       01  P-DECISION-TEXT              PIC X(60).
       01  P-STATUS                     PIC X(2).
       01  P-TRADE-ID                   PIC X(20).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CANCEL-REQ-ID
               P-DECISION P-CHECKER P-CHECKER-ROLE P-DECISION-TEXT
               P-STATUS P-TRADE-ID P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS P-TRADE-ID
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-REQUEST-ID TO WS-H-REQ
           MOVE P-CANCEL-REQ-ID TO WS-H-CXL-ID
      *> RULE WC-SP-004 SAME REQUEST ID -> SAME RESULT
           EXEC SQL
               SELECT RESULT_CODE, RESULT_MSG
                 INTO :WS-H-CODE, :WS-H-MSG
                 FROM WCL_TRD.TRD_SP_REQUEST_LOG
                WHERE REQUEST_ID = :WS-H-REQ
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-CODE TO P-RESULT-CODE
               MOVE WS-H-MSG  TO P-RESULT-MSG
               PERFORM 1100-READ-REQUEST
               EXEC SQL ROLLBACK END-EXEC
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 3000-DECIDE
           END-IF
           IF P-RESULT-CODE(1:1) NOT = '8'
               PERFORM 4000-LOG-REQUEST
           END-IF
           GOBACK.
       1100-READ-REQUEST.
           EXEC SQL
               SELECT COALESCE(TRADE_ID, ' '), COALESCE(MAKER, ' '),
                      COALESCE(STATUS, '  ')
                 INTO :WS-H-TRADE-ID, :WS-H-MAKER, :WS-H-RQ-STATUS
                 FROM WCL_TRD.TRD_CANCEL_REQ
                WHERE CANCEL_REQ_ID = :WS-H-CXL-ID
           END-EXEC
           IF SQLCODE = 0
               MOVE WS-H-TRADE-ID TO P-TRADE-ID
               MOVE WS-H-RQ-STATUS TO P-STATUS
           END-IF.
       2000-VALIDATE.
           EVALUATE TRUE
               WHEN P-CANCEL-REQ-ID = SPACES
                   MOVE 'TRDSP004 CANCEL REQUEST ID IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-DECISION NOT = 'A' AND P-DECISION NOT = 'R'
                   MOVE 'TRDSP004 DECISION MUST BE A OR R'
                     TO P-RESULT-MSG
               WHEN P-CHECKER = SPACES
                   MOVE 'TRDSP004 CHECKER USER IS REQUIRED'
                     TO P-RESULT-MSG
               WHEN P-DECISION = 'R' AND P-DECISION-TEXT = SPACES
                   MOVE 'TRDSP004 A REJECTION NEEDS A DECISION TEXT'
                     TO P-RESULT-MSG
           END-EVALUATE
           IF P-RESULT-MSG NOT = SPACES
               MOVE '1001' TO P-RESULT-CODE
               EXIT PARAGRAPH
           END-IF
      *> RULE CTR-BR-020 THE CHECKER OF A TRADE CANCEL HOLDS TRD-SUP
           IF P-CHECKER-ROLE NOT = 'TRD-SUP'
               MOVE '1403' TO P-RESULT-CODE
               STRING 'CTR-BR-020 CHECKER ' P-CHECKER ' ROLE '
                      P-CHECKER-ROLE ' - TRADE CANCEL NEEDS TRD-SUP'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       3000-DECIDE.
           PERFORM 1100-READ-REQUEST
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'TRDSP004 CANCEL REQUEST ' P-CANCEL-REQ-ID
                          ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
                   EXIT PARAGRAPH
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
                   EXIT PARAGRAPH
           END-EVALUATE
           IF WS-H-RQ-STATUS NOT = 'PE'
               MOVE '1409' TO P-RESULT-CODE
               STRING 'TRDSP004 CANCEL REQUEST ' P-CANCEL-REQ-ID
                      ' IS ' WS-H-RQ-STATUS ' - ONLY PE CAN BE DECIDED'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
      *> RULE CTR-BR-020 / GS-27 MAKER AND CHECKER ARE DIFFERENT USERS
           IF FUNCTION UPPER-CASE(P-CHECKER) =
              FUNCTION UPPER-CASE(WS-H-MAKER(1:8))
              AND WS-H-MAKER(9:32) = SPACES
               MOVE '1403' TO P-RESULT-CODE
               STRING 'CTR-BR-020 CHECKER ' P-CHECKER
                      ' IS THE MAKER OF ' P-CANCEL-REQ-ID
                      ' - SEGREGATION OF DUTIES'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-DECISION = 'A'
               MOVE 'AP' TO WS-H-NEW-STATUS
           ELSE
               MOVE 'RJ' TO WS-H-NEW-STATUS
           END-IF
           MOVE P-CHECKER TO WS-H-CHECKER
           MOVE P-CHECKER-ROLE TO WS-H-ROLE
           MOVE P-DECISION-TEXT TO WS-H-TEXT
           EXEC SQL
               UPDATE WCL_TRD.TRD_CANCEL_REQ
                  SET STATUS = :WS-H-NEW-STATUS,
                      CHECKER = TRIM(:WS-H-CHECKER),
                      CHECKER_ROLE = TRIM(:WS-H-ROLE),
                      DECISION_TEXT = NULLIF(TRIM(:WS-H-TEXT), ''),
                      DECIDED_TS = CURRENT_TIMESTAMP,
                      CHECKER_REQUEST_ID = :WS-H-REQ,
                      UPD_TS = CURRENT_TIMESTAMP,
                      UPD_SEQ = UPD_SEQ + 1
                WHERE CANCEL_REQ_ID = :WS-H-CXL-ID
                  AND STATUS = 'PE'
           END-EXEC
      *    OPTIMISTIC: ANOTHER CHECKER DECIDED BETWEEN READ AND UPDATE
           IF SQLCODE = 100
               MOVE '1409' TO P-RESULT-CODE
               STRING 'TRDSP004 CANCEL REQUEST ' P-CANCEL-REQ-ID
                      ' WAS DECIDED CONCURRENTLY'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-NEW-STATUS TO P-STATUS
           IF P-DECISION = 'A'
               STRING 'CANCEL REQUEST ' P-CANCEL-REQ-ID
                      ' APPROVED BY ' P-CHECKER ' - TRADE '
                      WS-H-TRADE-ID ' QUEUED FOR JTRDCXLP'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           ELSE
               STRING 'CANCEL REQUEST ' P-CANCEL-REQ-ID
                      ' REJECTED BY ' P-CHECKER
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF.
       4000-LOG-REQUEST.
           MOVE P-RESULT-CODE TO WS-H-CODE
           MOVE P-RESULT-MSG TO WS-H-MSG
           EXEC SQL
               INSERT INTO WCL_TRD.TRD_SP_REQUEST_LOG
                   (REQUEST_ID, SP_NAME, REF_ID, RESULT_CODE,
                    RESULT_MSG, CREATED_TS)
               VALUES (:WS-H-REQ, :WS-H-SP, :WS-H-CXL-ID,
                    :WS-H-CODE, :WS-H-MSG, CURRENT_TIMESTAMP)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
      *    LOCAL ONLY: OWN CONNECTION -> COMMIT HERE (SEE ORDSP001).
           EXEC SQL COMMIT END-EXEC.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
