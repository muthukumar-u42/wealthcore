      *================================================================*
      * ORDSP004 - PRE-TRADE CHECK ONLY ("WHAT-IF") STORED PROCEDURE   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ORDER ENTRY PORTAL (LIVE CHECK RESULTS ON THE TICKET).
      * SAME PARAMETERS AS ORDSP001 WITHOUT THE ORDER ID. RUNS THE SAME
      * VALIDATION PARAGRAPHS (COPY ORDCPVAL, WC-SP-005) AND WRITES    *
      * NOTHING, SO A REPEAT IS NATURALLY IDEMPOTENT (WC-SP-004).      *
      * RESULT : 0000 WOULD BE ACCEPTED; 1XXX REJECT + RULE ID; 8XXX.  *
      * RULES  : ORD-BR-001/002/003/010/012, WC-SP-002/004/005         *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDSP004.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-SEC                     PIC X(12).
       01  WS-H-STATUS                  PIC X(10).
       01  WS-H-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-H-LIMIT                   PIC S9(9)V9(6) COMP-3.
       COPY ORDCSHVR.
       COPY ORDCSUIT.
      *> GIXPP 1.0.21 LEAVES THE LAST WORKING-STORAGE COPY ACTIVE (AND
      *> COBC EXPANDS IT TWICE) WHEN A SECTION HEADER FOLLOWS IT, SO A
      *> DATA ITEM MUST CLOSE THE SECTION.
       01  WS-END-OF-WS                 PIC X(1).
       LINKAGE SECTION.
       COPY ORDCSP01.
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-SIDE
               P-SECURITY-ID P-QTY P-ORDER-TYPE P-LIMIT-PX P-TIF
               P-SOLICITED P-ENTERED-BY P-CHANNEL
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 2500-SUITABILITY
           END-IF
           IF P-RESULT-CODE = '0000'
               EVALUATE TRUE
                   WHEN SU-FAIL
                       MOVE WS-S-RULE-CODE TO P-RESULT-CODE
                       STRING WS-S-RULE-ID ' SUITABILITY FAIL - HITS: '
                              WS-S-RULES DELIMITED BY SIZE
                              INTO P-RESULT-MSG
                   WHEN SU-RESULT = 'WH'
                       STRING 'ORDSP004 PRE-TRADE CHECKS PASSED - '
                              'WARNINGS NEED ACKNOWLEDGEMENT: '
                              WS-S-RULES DELIMITED BY SIZE
                              INTO P-RESULT-MSG
                   WHEN OTHER
                       MOVE 'ORDSP004 ALL PRE-TRADE CHECKS PASSED' TO
                            P-RESULT-MSG
               END-EVALUATE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       COPY WCSPPROC.
      *> RULE WC-SP-005 SHARED VALIDATION PARAGRAPHS
       COPY ORDCPVAL.
       COPY ORDCPSUI.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
