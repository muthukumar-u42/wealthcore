      *================================================================*
      * REFSP014 - PARAMETER READ STORED PROCEDURE                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : FEE ENGINE, ORDER ENTRY (CHARGES WHAT-IF), CASH       *
      *          (MARGIN RATE), ADVISOR PORTAL.                        *
      * SAME ANSWER AS THE BATCH PARAMETER SERVICE REFU0400.           *
      * IN  : PARAMETER ID, AS-OF DATE (TRADE DATE FOR FEES, BUSINESS  *
      *       DATE FOR RATES; BLANK = TODAY).                          *
      * OUT : VALUE (8 DECIMALS), EFFECTIVE RANGE, APPROVER,           *
      *       DESCRIPTION OF THE ROW EFFECTIVE ON THE AS-OF DATE.      *
      * REF-BR-040: RANGES MUST NOT OVERLAP - TWO ROWS EFFECTIVE ON    *
      * THE SAME DATE IS A DATA ERROR (1409), NEVER A SILENT PICK.     *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1001 BAD ID / DATE; 1404 UNKNOWN PARAMETER   *
      *          OR NO VALUE EFFECTIVE ON THE DATE; 1409 OVERLAPPING   *
      *          RANGES; 8XXX TECHNICAL.                               *
      * RULES  : REF-BR-040, REF-BR-042                                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP014.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
       01  WS-H-ID                      PIC X(16).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-CNT                     PIC S9(9) COMP-3.
       01  WS-H-VALUE                   PIC S9(9)V9(8) COMP-3.
       01  WS-H-FROM                    PIC X(10).
       01  WS-H-TO                      PIC X(10).
       01  WS-H-APPR                    PIC X(40).
       01  WS-H-DESC                    PIC X(40).
       01  WS-D9                        PIC 9(8).
       01  WS-TODAY                     PIC X(21).
       01  WS-E-VALUE                   PIC -(9)9.9(8).
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-PARAM-ID                   PIC X(16).
       01  P-AS-OF                      PIC X(8).
       01  P-VALUE                      PIC S9(9)V9(8)
                                        SIGN LEADING SEPARATE.
       01  P-EFF-FROM                   PIC X(8).
       01  P-EFF-TO                     PIC X(8).
       01  P-APPROVED-BY                PIC X(8).
       01  P-DESCRIPTION                PIC X(40).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-PARAM-ID P-AS-OF
               P-VALUE P-EFF-FROM P-EFF-TO P-APPROVED-BY
               P-DESCRIPTION P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-EFF-FROM P-EFF-TO P-APPROVED-BY
                          P-DESCRIPTION P-RESULT-MSG
           MOVE 0 TO P-VALUE
           MOVE '0000' TO P-RESULT-CODE
           MOVE FUNCTION UPPER-CASE(P-PARAM-ID) TO WS-H-ID
           IF WS-H-ID = SPACES
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'REF-BR-040 PARAMETER ID IS REQUIRED'
                 TO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE P-AS-OF TO WS-H-ASOF
           IF WS-H-ASOF = SPACES
               MOVE FUNCTION CURRENT-DATE TO WS-TODAY
               MOVE WS-TODAY(1:8) TO WS-H-ASOF
           END-IF
           IF WS-H-ASOF IS NOT NUMERIC
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'AS-OF DATE MUST BE YYYYMMDD' TO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE WS-H-ASOF TO WS-D9
           IF FUNCTION TEST-DATE-YYYYMMDD(WS-D9) NOT = 0
               MOVE '1001' TO P-RESULT-CODE
               MOVE 'AS-OF DATE IS NOT A VALID DATE' TO P-RESULT-MSG
               GOBACK
           END-IF
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           PERFORM 2000-COUNT-EFFECTIVE
           IF P-RESULT-CODE = '0000'
               EVALUATE TRUE
                   WHEN WS-H-CNT = 0
                       PERFORM 2100-WHY-NONE
                   WHEN WS-H-CNT > 1
                       MOVE '1409' TO P-RESULT-CODE
                       STRING 'REF-BR-040 ' DELIMITED BY SIZE
                              WS-H-ID DELIMITED BY SPACE
                              ' HAS OVERLAPPING RANGES ON '
                              WS-H-ASOF DELIMITED BY SIZE
                              INTO P-RESULT-MSG
                   WHEN OTHER
                       PERFORM 3000-READ-VALUE
               END-EVALUATE
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
      *> RULE REF-BR-040 EFFECTIVE-FROM <= AS-OF <= EFFECTIVE-TO
       2000-COUNT-EFFECTIVE.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = TRIM(:WS-H-ID)
                  AND EFF_FROM <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= TO_DATE(:WS-H-ASOF, 'YYYYMMDD'))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
           END-IF.
       2100-WHY-NONE.
           EXEC SQL
               SELECT COUNT(*) INTO :WS-H-CNT
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = TRIM(:WS-H-ID)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE '1404' TO P-RESULT-CODE
           IF WS-H-CNT = 0
               STRING 'PARAMETER ' DELIMITED BY SIZE
                      WS-H-ID DELIMITED BY SPACE
                      ' NOT FOUND' DELIMITED BY SIZE
                      INTO P-RESULT-MSG
           ELSE
               STRING 'REF-BR-040 ' DELIMITED BY SIZE
                      WS-H-ID DELIMITED BY SPACE
                      ' HAS NO VALUE EFFECTIVE ON '
                      WS-H-ASOF DELIMITED BY SIZE
                      INTO P-RESULT-MSG
           END-IF.
       3000-READ-VALUE.
           EXEC SQL
               SELECT VALUE,
                      CAST(EFF_FROM AS CHAR(10)),
                      COALESCE(CAST(EFF_TO AS CHAR(10)), '9999-12-31'),
                      COALESCE(APPROVED_BY, ' '),
                      COALESCE(DESCRIPTION, ' ')
                 INTO :WS-H-VALUE, :WS-H-FROM, :WS-H-TO, :WS-H-APPR,
                      :WS-H-DESC
                 FROM WCL_REF.REF_REG_PARAM
                WHERE PARAM_ID = TRIM(:WS-H-ID)
                  AND EFF_FROM <= TO_DATE(:WS-H-ASOF, 'YYYYMMDD')
                  AND (EFF_TO IS NULL
                       OR EFF_TO >= TO_DATE(:WS-H-ASOF, 'YYYYMMDD'))
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 9000-SQL-ERROR
               EXIT PARAGRAPH
           END-IF
           MOVE WS-H-VALUE TO P-VALUE
           STRING WS-H-FROM(1:4) WS-H-FROM(6:2) WS-H-FROM(9:2)
                  DELIMITED BY SIZE INTO P-EFF-FROM
           STRING WS-H-TO(1:4) WS-H-TO(6:2) WS-H-TO(9:2)
                  DELIMITED BY SIZE INTO P-EFF-TO
           MOVE WS-H-APPR TO P-APPROVED-BY
           MOVE WS-H-DESC TO P-DESCRIPTION
           MOVE WS-H-VALUE TO WS-E-VALUE
           STRING WS-H-ID DELIMITED BY SPACE
                  ' = ' FUNCTION TRIM(WS-E-VALUE) ' ON '
                  WS-H-ASOF ' (EFFECTIVE ' P-EFF-FROM '-' P-EFF-TO
                  ')' DELIMITED BY SIZE INTO P-RESULT-MSG.
       COPY WCSPPROC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE.
       9999-END-OF-PROGRAM.
           GOBACK.
