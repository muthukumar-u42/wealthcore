      *================================================================*
      * ADVB1600 - RE-ATTRIBUTION AFTER A RETROACTIVE SPLIT CHANGE     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ADV-BR-043. A RETROACTIVE SPLIT AGREEMENT IN                   *
      * WCL_ADV.ADV_SPLIT_AGREEMENT (EFF FROM ON OR BEFORE THE DATE    *
      * IT WAS STORED) MOVES COMMISSION CREDIT BETWEEN ADVISORS WITH   *
      * OFFSETTING LEGS. THE OFFSETTING LEGS ARE WRITTEN IN THE        *
      * CURRENT COMPENSATION PERIOD, SOURCE 'REAT', SO T12 CHANGES     *
      * FOR FUTURE MONTHS ONLY AND EARLIER PAID PERIODS ARE NOT        *
      * RESTATED.                                                      *
      * IF DATASRC IS UNSET THE STEP ENDS RC 0 AND CHANGES NOTHING.    *
      * A REAT KEY ALREADY PRESENT IS NOT WRITTEN AGAIN (RERUN SAFE).  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVB1600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT ACCT-FILE ASSIGN TO CLIACCT
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT PROD-FILE ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS-PR.
           SELECT REJECT-FILE ASSIGN TO REJECTS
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
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCPGMWS.
       COPY ADVCPROD.
       COPY WCTRDREC.
       COPY CLICACCT.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-AC                     PIC X(2).
       01  WS-FS-PR                     PIC X(2).
       01  WS-DATASRC                   PIC X(64).
       01  WS-DBUSR                     PIC X(64).
       01  WS-DBPWD                     PIC X(64).
       01  WS-SKIP                      PIC X(1) VALUE 'N'.
       01  WS-TEOF                       PIC X(1) VALUE 'N'.
       01  WS-PEOF                      PIC X(1) VALUE 'N'.
       01  WS-PERIOD                    PIC 9(6).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-A                         PIC S9(4) COMP.
       01  WS-NAGR                      PIC S9(4) COMP VALUE 0.
       01  WS-NLEG                      PIC S9(4) COMP VALUE 0.
       01  WS-NADV                      PIC S9(4) COMP VALUE 0.
       01  WS-PRIMARY                   PIC S9(4) COMP VALUE 0.
       01  WS-C-AGR                     PIC 9(5) VALUE 0.
       01  WS-C-TRD                     PIC 9(7) VALUE 0.
       01  WS-C-WRITE                   PIC 9(7) VALUE 0.
       01  WS-C-DUP                     PIC 9(7) VALUE 0.
       01  WS-TOTAL                     PIC S9(11)V99 COMP-3.
       01  WS-NEW                       PIC S9(11)V99 COMP-3.
       01  WS-DELTA                     PIC S9(11)V99 COMP-3.
       01  WS-ALLOC                     PIC S9(11)V99 COMP-3.
       01  WS-ED-AMT                    PIC -(11)9.99.
       01  WS-TRADE-DATE                PIC 9(8).
       01  WS-REP                       PIC X(8).
       01  WS-H-AGR                     PIC X(12).
       01  WS-H-REP                     PIC X(8).
       01  WS-H-FROM                    PIC X(8).
       01  WS-H-TO                      PIC X(8).
       01  WS-H-UPD                     PIC X(8).
       01  WS-H-ADV                     PIC X(20).
       01  WS-H-ROLE                    PIC X(1).
       01  WS-H-PCT                     PIC X(20).
       01  WS-AGR.
           05  WS-AGR-ROW OCCURS 20.
               10  WS-AGR-ID            PIC X(12).
               10  WS-AGR-REP           PIC X(8).
               10  WS-AGR-FROM          PIC 9(8).
               10  WS-AGR-TO            PIC 9(8).
       01  WS-LEG.
           05  WS-LEG-ROW OCCURS 4.
               10  WS-LEG-ADV           PIC X(8).
               10  WS-LEG-ROLE          PIC X(1).
               10  WS-LEG-PCT           PIC S9(3)V9(4) COMP-3.
       01  WS-CUR.
           05  WS-CUR-ROW OCCURS 12.
               10  WS-CUR-ADV           PIC X(8).
               10  WS-CUR-AMT           PIC S9(11)V99 COMP-3.
               10  WS-CUR-NEW           PIC S9(11)V99 COMP-3.
               10  WS-CUR-ROLE          PIC X(1).
               10  WS-CUR-PCT           PIC S9(3)V9(4) COMP-3.
       PROCEDURE DIVISION.
       0000-MAIN.
           PERFORM 9000-RUN-INIT
           PERFORM 1000-CONNECT
           IF WS-SKIP = 'Y'
               DISPLAY 'ADVB1600 SKIP NO DATASRC (RC 0)'
               PERFORM 9800-RUN-TERM
               GOBACK
           END-IF
           PERFORM 2000-LOAD-AGREEMENTS
           IF WS-NAGR = 0
               DISPLAY 'ADVB1600 NO RETROACTIVE SPLIT AGREEMENT'
           ELSE
               OPEN INPUT TRDMAST-FILE ACCT-FILE
               OPEN I-O PROD-FILE
               OPEN OUTPUT REJECT-FILE
               OPEN EXTEND AUDHIST-FILE
               PERFORM VARYING WS-A FROM 1 BY 1
                       UNTIL WS-A > WS-NAGR
                   PERFORM 3000-ONE-AGREEMENT
               END-PERFORM
               CLOSE TRDMAST-FILE ACCT-FILE PROD-FILE
                     REJECT-FILE AUDHIST-FILE
           END-IF
           DISPLAY 'ADVB1600 REATTRIBUTION ' RX-BUS-DATE
                   ' AGREEMENTS ' WS-C-AGR
                   ' TRADES ' WS-C-TRD
                   ' LEGS ' WS-C-WRITE
                   ' ALREADY ' WS-C-DUP
           EXEC SQL COMMIT END-EXEC
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-CONNECT.
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           IF WS-DATASRC = SPACES
               MOVE 'Y' TO WS-SKIP
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE NOT = 0
               DISPLAY 'ADVB1600 CONNECT FAILED ' SQLCODE
               MOVE 8 TO RETURN-CODE
               MOVE 'Y' TO WS-SKIP
           END-IF.
       2000-LOAD-AGREEMENTS.
           MOVE SPACE TO GIXSQL-CI-F-ADVB1600-AGRCUR
           EXEC SQL
               DECLARE AGRCUR CURSOR FOR
               SELECT AGREEMENT_ID,
                      COALESCE(REP_CODE, ' '),
                      COALESCE(TO_CHAR(EFF_FROM, 'YYYYMMDD'), '0'),
                      COALESCE(TO_CHAR(EFF_TO, 'YYYYMMDD'), '0'),
                      TO_CHAR(UPD_TS, 'YYYYMMDD')
                 FROM WCL_ADV.ADV_SPLIT_AGREEMENT
                WHERE EFF_FROM IS NOT NULL
                  AND EFF_FROM <= UPD_TS::DATE
                ORDER BY REP_CODE, EFF_FROM
           END-EXEC
           EXEC SQL OPEN AGRCUR END-EXEC
           IF SQLCODE NOT = 0
               DISPLAY 'ADVB1600 OPEN AGREEMENTS ' SQLCODE
               MOVE 8 TO RETURN-CODE
               EXIT PARAGRAPH
           END-IF
           PERFORM UNTIL SQLCODE = 100 OR WS-NAGR >= 20
               EXEC SQL
                   FETCH AGRCUR
                    INTO :WS-H-AGR, :WS-H-REP, :WS-H-FROM,
                         :WS-H-TO, :WS-H-UPD
               END-EXEC
               IF SQLCODE = 0
                   ADD 1 TO WS-NAGR
                   MOVE WS-H-AGR TO WS-AGR-ID(WS-NAGR)
                   MOVE WS-H-REP TO WS-AGR-REP(WS-NAGR)
                   MOVE FUNCTION NUMVAL(WS-H-FROM)
                     TO WS-AGR-FROM(WS-NAGR)
                   MOVE FUNCTION NUMVAL(WS-H-TO)
                     TO WS-AGR-TO(WS-NAGR)
               END-IF
           END-PERFORM
           EXEC SQL CLOSE AGRCUR END-EXEC.
       3000-ONE-AGREEMENT.
           PERFORM 3100-LOAD-LEGS
           IF WS-NLEG < 2
               DISPLAY 'ADVB1600 SKIP '
                       WS-AGR-ID(WS-A) ' LEGS ' WS-NLEG
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-C-AGR
           MOVE 'N' TO WS-TEOF
           CLOSE TRDMAST-FILE
           OPEN INPUT TRDMAST-FILE
           PERFORM UNTIL WS-TEOF = 'Y'
               READ TRDMAST-FILE NEXT RECORD
                   INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-TEOF
               END-READ
               IF WS-TEOF NOT = 'Y'
                   PERFORM 3200-ONE-TRADE
               END-IF
           END-PERFORM.
       3100-LOAD-LEGS.
           MOVE 0 TO WS-NLEG
           MOVE WS-AGR-ID(WS-A) TO WS-H-AGR
           MOVE SPACE TO GIXSQL-CI-F-ADVB1600-LEGCUR
           EXEC SQL
               DECLARE LEGCUR CURSOR FOR
               SELECT ADVISOR_ID,
                      COALESCE(ROLE, ' '),
                      COALESCE(PCT, '0')
                 FROM WCL_ADV.ADV_SPLIT_LEG
                WHERE RUN_ID = TRIM(:WS-H-AGR)
                ORDER BY ADVISOR_ID
           END-EXEC
           EXEC SQL OPEN LEGCUR END-EXEC
           PERFORM UNTIL SQLCODE = 100 OR WS-NLEG >= 4
               EXEC SQL
                   FETCH LEGCUR
                    INTO :WS-H-ADV, :WS-H-ROLE, :WS-H-PCT
               END-EXEC
               IF SQLCODE = 0
                   ADD 1 TO WS-NLEG
                   MOVE WS-H-ADV TO WS-LEG-ADV(WS-NLEG)
                   PERFORM 3110-STRIP-PREFIX
                   MOVE WS-H-ROLE TO WS-LEG-ROLE(WS-NLEG)
                   MOVE FUNCTION NUMVAL(WS-H-PCT)
                     TO WS-LEG-PCT(WS-NLEG)
               END-IF
           END-PERFORM
           EXEC SQL CLOSE LEGCUR END-EXEC.
       3110-STRIP-PREFIX.
           MOVE 0 TO WS-K
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 20
               IF WS-H-ADV(WS-I:1) = ':'
                   MOVE WS-I TO WS-K
                   EXIT PERFORM
               END-IF
           END-PERFORM
           IF WS-K > 0
               MOVE WS-H-ADV(WS-K + 1:) TO WS-LEG-ADV(WS-NLEG)
           END-IF.
       3200-ONE-TRADE.
           IF TR-ADV-SPLIT-CNT <= 0
               EXIT PARAGRAPH
           END-IF
           MOVE TR-TRADE-DATE TO WS-TRADE-DATE
           IF WS-TRADE-DATE = 0
               MOVE TR-BUS-DATE TO WS-TRADE-DATE
           END-IF
           IF WS-TRADE-DATE < WS-AGR-FROM(WS-A)
               EXIT PARAGRAPH
           END-IF
           IF WS-AGR-TO(WS-A) > 0
              AND WS-TRADE-DATE > WS-AGR-TO(WS-A)
               EXIT PARAGRAPH
           END-IF
           IF WS-TRADE-DATE > RX-BUS-DATE
               EXIT PARAGRAPH
           END-IF
           MOVE TR-ACCOUNT-NO TO ACF-KEY
           READ ACCT-FILE INTO CLI-ACCOUNT-REC
               INVALID KEY EXIT PARAGRAPH
           END-READ
           IF AC-REP-CODE NOT = WS-AGR-REP(WS-A)
               EXIT PARAGRAPH
           END-IF
           PERFORM 3300-CURRENT-CREDIT
           IF WS-TOTAL = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-C-TRD
           PERFORM 3400-NEW-CREDIT
           PERFORM 3500-WRITE-OFFSETS.
       3300-CURRENT-CREDIT.
           MOVE 0 TO WS-TOTAL WS-NADV
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               MOVE SPACES TO WS-CUR-ADV(WS-I)
               MOVE 0 TO WS-CUR-AMT(WS-I) WS-CUR-NEW(WS-I)
               MOVE SPACES TO WS-CUR-ROLE(WS-I)
               MOVE 0 TO WS-CUR-PCT(WS-I)
           END-PERFORM
           MOVE LOW-VALUES TO PRF-KEY
           START PROD-FILE KEY IS >= PRF-KEY
           MOVE 'N' TO WS-PEOF
           IF WS-FS-PR NOT = '00' AND WS-FS-PR NOT = '23'
               MOVE 'Y' TO WS-PEOF
           END-IF
           PERFORM UNTIL WS-PEOF = 'Y'
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-PEOF
               END-READ
               IF WS-PEOF NOT = 'Y'
                  AND PD-TRADE-ID = TR-TRADE-ID
                  AND (PD-SOURCE = 'COMM' OR PD-SOURCE = 'CLAW'
                       OR PD-SOURCE = 'REAT')
                   ADD PD-CREDIT TO WS-TOTAL
                   PERFORM 3310-ADD-CURRENT
               END-IF
           END-PERFORM.
       3310-ADD-CURRENT.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NADV
               IF WS-CUR-ADV(WS-I) = PD-ADVISOR-ID
                   ADD PD-CREDIT TO WS-CUR-AMT(WS-I)
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           IF WS-NADV < 12
               ADD 1 TO WS-NADV
               MOVE PD-ADVISOR-ID TO WS-CUR-ADV(WS-NADV)
               MOVE PD-CREDIT TO WS-CUR-AMT(WS-NADV)
           END-IF.
       3400-NEW-CREDIT.
           MOVE 0 TO WS-ALLOC WS-PRIMARY
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-NLEG
               COMPUTE WS-NEW ROUNDED =
                   WS-TOTAL * WS-LEG-PCT(WS-J) / 100
               IF WS-LEG-ROLE(WS-J) = 'P'
                   MOVE WS-J TO WS-PRIMARY
               ELSE
                   ADD WS-NEW TO WS-ALLOC
               END-IF
               PERFORM 3410-SET-NEW
           END-PERFORM
           IF WS-PRIMARY > 0
               COMPUTE WS-NEW = WS-TOTAL - WS-ALLOC
               MOVE WS-LEG-ADV(WS-PRIMARY) TO PD-ADVISOR-ID
               PERFORM 3410-SET-NEW-PRIMARY
           END-IF.
       3410-SET-NEW.
           IF WS-LEG-ROLE(WS-J) = 'P'
               EXIT PARAGRAPH
           END-IF
           MOVE WS-LEG-ADV(WS-J) TO PD-ADVISOR-ID
           PERFORM 3420-STORE-NEW.
       3410-SET-NEW-PRIMARY.
           PERFORM 3420-STORE-NEW.
       3420-STORE-NEW.
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NADV
               IF WS-CUR-ADV(WS-I) = PD-ADVISOR-ID
                   MOVE WS-NEW TO WS-CUR-NEW(WS-I)
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           IF WS-NADV < 12
               ADD 1 TO WS-NADV
               MOVE PD-ADVISOR-ID TO WS-CUR-ADV(WS-NADV)
               MOVE 0 TO WS-CUR-AMT(WS-NADV)
               MOVE WS-NEW TO WS-CUR-NEW(WS-NADV)
           END-IF.
       3500-WRITE-OFFSETS.
           MOVE RX-BUS-DATE(1:6) TO WS-PERIOD
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NADV
               COMPUTE WS-DELTA =
                   WS-CUR-NEW(WS-I) - WS-CUR-AMT(WS-I)
               IF WS-DELTA NOT = 0
                   PERFORM 3600-WRITE-LEG
               END-IF
           END-PERFORM.
       3600-WRITE-LEG.
           INITIALIZE ADV-PROD-REC
           MOVE WS-CUR-ADV(WS-I) TO PD-ADVISOR-ID
           MOVE WS-PERIOD TO PD-PERIOD
           MOVE TR-TRADE-ID TO PD-TRADE-ID
           MOVE 9 TO PD-LEG-NO
           MOVE PD-KEY TO PRF-KEY
           READ PROD-FILE
               INVALID KEY CONTINUE
               NOT INVALID KEY
                   ADD 1 TO WS-C-DUP
                   EXIT PARAGRAPH
           END-READ
           MOVE RX-BUS-DATE TO PD-BUS-DATE
           MOVE 'REAT' TO PD-SOURCE
           MOVE WS-DELTA TO PD-CREDIT
           MOVE 'L' TO PD-STATUS
           MOVE RX-RUN-ID TO PD-RUN-ID
           MOVE WS-AGR-ID(WS-A) TO PD-ORIG-TRADE-ID
           MOVE ADV-PROD-REC TO PRF-REC
           WRITE PRF-REC
           ADD 1 TO WS-C-WRITE
           MOVE PD-CREDIT TO WS-ED-AMT
           DISPLAY 'ADVB1600 ' PD-ADVISOR-ID ' '
                   PD-TRADE-ID ' REAT ' WS-ED-AMT.
       COPY WCPSTD.
