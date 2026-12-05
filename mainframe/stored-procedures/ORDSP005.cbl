      *================================================================*
      * ORDSP005 - ORDER STATUS INQUIRY STORED PROCEDURE               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR WORKSTATION / ORDER ENTRY PORTAL.             *
      * IN  : ORDER ID.  OUT: STATUS, ACCOUNT, SIDE, SECURITY, QTY,    *
      *       ORDER TYPE, LIMIT PRICE, TIF, CREATED TIMESTAMP.         *
      * READ ONLY (WC-SP-004 IDEMPOTENT BY NATURE).                    *
      * RESULT : 0000 FOUND; 1404 ORDER NOT FOUND; 8XXX TECHNICAL.     *
      * RULES  : WC-SP-002, WC-SP-004                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP005.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ORDER-ID                PIC X(16).
       01  WS-H-STATUS                  PIC X(2).
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SIDE                    PIC X(2).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-TYPE                    PIC X(2).
       01  WS-H-LIMIT                   PIC S9(9)V9(6) COMP-3.
       01  WS-H-TIF                     PIC X(3).
       01  WS-H-TS                      PIC X(26).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ORDER-ID                   PIC X(16).
       01  P-STATUS                     PIC X(2).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-SIDE                       PIC X(2).
       01  P-SECURITY-ID                PIC X(12).
       01  P-QTY                        PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  P-ORDER-TYPE                 PIC X(2).
       01  P-LIMIT-PX                   PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  P-TIF                        PIC X(3).
       01  P-CREATED-TS                 PIC X(26).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ORDER-ID P-STATUS
               P-ACCOUNT-NO P-SIDE P-SECURITY-ID P-QTY P-ORDER-TYPE
               P-LIMIT-PX P-TIF P-CREATED-TS P-RESULT-CODE
               P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-STATUS P-ACCOUNT-NO P-SIDE
                          P-SECURITY-ID P-ORDER-TYPE P-TIF
                          P-CREATED-TS
           MOVE 0 TO P-QTY P-LIMIT-PX
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-ORDER-ID TO WS-H-ORDER-ID
           EXEC SQL
               SELECT STATUS, ACCOUNT_NO, SIDE, SECURITY_ID, QTY,
                      ORDER_TYPE, COALESCE(LIMIT_PX, 0), TIF,
                      TO_CHAR(CREATED_TS, 'YYYY-MM-DD-HH24.MI.SS.US')
                 INTO :WS-H-STATUS, :WS-H-ACCT, :WS-H-SIDE, :WS-H-SEC,
                      :WS-H-QTY, :WS-H-TYPE, :WS-H-LIMIT, :WS-H-TIF,
                      :WS-H-TS
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :WS-H-ORDER-ID
           END-EXEC
           EVALUATE TRUE
               WHEN SQLCODE = 100
                   MOVE '1404' TO P-RESULT-CODE
                   STRING 'ORDSP005 ORDER ' P-ORDER-ID ' NOT FOUND'
                       DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN SQLCODE NOT = 0
                   PERFORM 9000-SQL-ERROR
               WHEN OTHER
                   MOVE WS-H-STATUS TO P-STATUS
                   MOVE WS-H-ACCT   TO P-ACCOUNT-NO
                   MOVE WS-H-SIDE   TO P-SIDE
                   MOVE WS-H-SEC    TO P-SECURITY-ID
                   MOVE WS-H-QTY    TO P-QTY
                   MOVE WS-H-TYPE   TO P-ORDER-TYPE
                   MOVE WS-H-LIMIT  TO P-LIMIT-PX
                   MOVE WS-H-TIF    TO P-TIF
                   MOVE WS-H-TS     TO P-CREATED-TS
                   STRING 'ORDER ' P-ORDER-ID ' STATUS ' WS-H-STATUS
                       DELIMITED BY SIZE INTO P-RESULT-MSG
           END-EVALUATE
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
