      *================================================================*
      * ADVSP006 - PAYOUT STATEMENT INQUIRY                            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : ADVISOR MANAGEMENT SERVICE, PAYOUT STATEMENT VIEWER. *
      * IN  : ADVISOR ID, PERIOD YYYYMM.                              *
      * OUT : GROSS PRODUCTION, ADJUSTED PRODUCTION, PAYOUT,          *
      *       DEFERRED, CLAWBACKS, NET.                               *
      * ADV-BR-061: PAYOUT STATEMENT PER ADVISOR AND PERIOD.          *
      * READS WCL_ADV.ADV_PAYOUT. READ ONLY. NO REQUEST LOG.           *
      * RESULT : 0000 FOUND; 1001 BAD INPUT; 1404 NO STATEMENT.       *
      * RULES  : ADV-BR-061, WC-SP-002                                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVSP006.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ADV                     PIC X(8).
       01  WS-H-PERIOD                  PIC X(6).
       01  WS-H-GROSS                   PIC S9(15)V99 COMP-3.
       01  WS-H-ADJ                     PIC S9(15)V99 COMP-3.
       01  WS-H-PAY                     PIC X(40).
       01  WS-H-DEF                     PIC X(40).
       01  WS-H-CLAW                    PIC X(40).
       01  WS-H-NET                     PIC S9(15)V99 COMP-3.
       01  WS-ED                        PIC -(14)9.99.
       LINKAGE SECTION.
       01  P-ADVISOR-ID                 PIC X(8).
       01  P-PERIOD                     PIC X(6).
       01  P-GROSS-PROD                 PIC X(20).
       01  P-ADJUSTED-PROD              PIC X(20).
       01  P-PAYOUT                     PIC X(40).
       01  P-DEFERRED                   PIC X(40).
       01  P-CLAWBACKS                  PIC X(40).
       01  P-NET                        PIC X(20).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-ADVISOR-ID P-PERIOD
               P-GROSS-PROD P-ADJUSTED-PROD P-PAYOUT P-DEFERRED
               P-CLAWBACKS P-NET P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-GROSS-PROD P-ADJUSTED-PROD
                          P-PAYOUT P-DEFERRED P-CLAWBACKS P-NET
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           INSPECT P-ADVISOR-ID REPLACING ALL LOW-VALUES BY SPACES
           INSPECT P-PERIOD REPLACING ALL LOW-VALUES BY SPACES
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(P-ADVISOR-ID))
             TO P-ADVISOR-ID
           PERFORM 2000-VALIDATE
           IF P-RESULT-CODE = '0000'
               PERFORM 4000-INQUIRE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       2000-VALIDATE.
           IF P-ADVISOR-ID(1:3) NOT = 'ADV'
              OR P-ADVISOR-ID(4:5) IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADV-BR-001 ADVISOR ID MUST BE ADV + 5 DIGITS'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-PERIOD IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP006 PERIOD MUST BE YYYYMM' TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF P-PERIOD(5:2) < '01' OR P-PERIOD(5:2) > '12'
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'ADVSP006 PERIOD MUST BE YYYYMM' TO P-RESULT-MSG
           END-IF.
       4000-INQUIRE.
           MOVE P-ADVISOR-ID TO WS-H-ADV
           MOVE P-PERIOD TO WS-H-PERIOD
           EXEC SQL
               SELECT COALESCE(GROSS_PROD, 0),
                      COALESCE(ADJUSTED_PROD, 0),
                      COALESCE(PAYOUT, ' '),
                      COALESCE(DEFERRED, ' '),
                      COALESCE(CLAWBACKS, ' '),
                      COALESCE(NET, 0)
                 INTO :WS-H-GROSS, :WS-H-ADJ, :WS-H-PAY,
                      :WS-H-DEF, :WS-H-CLAW, :WS-H-NET
                 FROM WCL_ADV.ADV_PAYOUT
                WHERE ADVISOR_ID = TRIM(:WS-H-ADV)
                  AND PERIOD = CAST(:WS-H-PERIOD AS INTEGER)
           END-EXEC
           IF SQLCODE = 100
               MOVE '1404' TO P-RESULT-CODE
               MOVE 'ADVSP006 PAYOUT STATEMENT NOT FOUND'
                 TO P-RESULT-MSG
               EXIT PARAGRAPH
           END-IF
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-GROSS TO WS-ED
           MOVE FUNCTION TRIM(WS-ED) TO P-GROSS-PROD
           MOVE WS-H-ADJ TO WS-ED
           MOVE FUNCTION TRIM(WS-ED) TO P-ADJUSTED-PROD
           MOVE WS-H-PAY TO P-PAYOUT
           MOVE WS-H-DEF TO P-DEFERRED
           MOVE WS-H-CLAW TO P-CLAWBACKS
           MOVE WS-H-NET TO WS-ED
           MOVE FUNCTION TRIM(WS-ED) TO P-NET
           STRING 'PAYOUT STATEMENT ' FUNCTION TRIM(P-ADVISOR-ID)
                  ' ' P-PERIOD ' FOUND'
               DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
