      *================================================================*
      * POSR8100 - DAILY POSITION AND TAX-LOT TRANSACTION REPORT       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JPOSRTRN STEP PT010 (DAILY 22:26 ET).                      *
      *   1 EVERY LOT ACTION STAMPED ON TRDMAST TODAY (STAGE POS):     *
      *     LO LOT OPENED BY A BUY, LR LOTS RELIEVED BY A SELL,        *
      *     LI LOTS REINSTATED / BUY LOT CLOSED BY A CANCEL, WITH THE  *
      *     QUANTITY, COST BASIS, REALISED GAIN SHORT / LONG TERM,     *
      *     WASH-SALE DISALLOWED AND THE POSITION QUANTITY AFTER;      *
      *   2 EVERY POSITION WITH ACTIVITY TODAY (POSMAST): TRADE-DATE / *
      *     SETTLE-DATE QUANTITY, TOTAL BASIS, OPEN LOTS;              *
      *   3 TOTALS BY ACTION, BASIS OPENED / RELIEVED, GAINS.          *
      * READ : TRDMAST, POSMAST (KSDS, SEQUENTIAL)                     *
      * OUT  : RPTOUT -> WCL.POS.JPOSRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: POS-BR-010..014 (REPORTED), WC-NFR-004                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. POSR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
           SELECT POS-FILE     ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PSF-KEY FILE STATUS IS WS-FS-PS.
           SELECT RPT-FILE     ASSIGN TO RPTOUT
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
       FD  POS-FILE.
       01  PSF-REC.
           05  PSF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       COPY POSCPOSM.
       01  WS-FS-TM                     PIC X(2).
       01  WS-FS-PS                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-ACTION                    PIC X(12).
       01  WS-E-QTY                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-TDQ                     PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-QTY2                    PIC -Z,ZZZ,ZZ9.99.
       01  WS-E-BASIS                   PIC ---,---,--9.99.
       01  WS-E-ST                      PIC ---,--9.99.
       01  WS-E-LT                      PIC ---,--9.99.
       01  WS-E-WASH                    PIC --,--9.99.
       01  WS-E-LOTS                    PIC ZZZZ9.
      *> ACTIONS 1 LO  2 LR  3 LI
       01  WS-ACT-NAMES                 PIC X(36) VALUE
           'LOT OPENED  LOTS RELVD  REINSTATED  '.
       01  WS-ACT-NAME REDEFINES WS-ACT-NAMES PIC X(12) OCCURS 3.
       01  WS-AC-TOT.
           05  WS-AC OCCURS 3.
               10  WS-AC-CNT            PIC 9(7) VALUE 0.
               10  WS-AC-BASIS          PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-TOT.
           05  WS-EVT-CNT               PIC 9(7) VALUE 0.
           05  WS-POS-CNT               PIC 9(7) VALUE 0.
           05  WS-T-ST                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-LT                  PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-T-WASH                PIC S9(13)V99 COMP-3 VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'POSR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE POS-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00' OR WS-FS-PS NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST / POSMAST'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'POS' TO RP-APP
           MOVE 'DAILY POSITION / TAX-LOT TRANSACTION REPORT'
             TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-LOT-ACTIONS
           PERFORM 2000-POSITIONS
           PERFORM 3000-TOTALS
           PERFORM 8090-RPT-CLOSE
           COMPUTE WS-CTL-COUNT = WS-EVT-CNT + WS-POS-CNT
           MOVE WS-AC-BASIS(1) TO WS-CTL-AMOUNT
           CLOSE TRDMAST-FILE POS-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOT-ACTIONS.
           MOVE 'LOT ACTIONS STAMPED TODAY (TRDMAST, STAGE POS)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  'ACTION                QTY     COST BASIS'
                  '   GAIN ST    GAIN LT     WASH     QTY AFTER'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
                       IF TR-AUD-STAGE(WS-I) = 'POS'
                          AND TR-AUD-BUS-DATE(WS-I) = RX-BUS-DATE
                           PERFORM 1100-ACTION-LINE
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM
           IF WS-EVT-CNT = 0
               MOVE '   NONE - NO LOT ACTIONS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ACTION-LINE.
           EVALUATE TR-AUD-STATUS(WS-I)
               WHEN 'LO'  MOVE 1 TO WS-J
               WHEN 'LR'  MOVE 2 TO WS-J
               WHEN 'LI'  MOVE 3 TO WS-J
               WHEN OTHER MOVE 0 TO WS-J
           END-EVALUATE
           IF WS-J = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-EVT-CNT
           ADD 1 TO WS-AC-CNT(WS-J)
           ADD TR-COST-BASIS TO WS-AC-BASIS(WS-J)
           ADD TR-RGL-ST TO WS-T-ST
           ADD TR-RGL-LT TO WS-T-LT
           ADD TR-WASH-DISALLOWED TO WS-T-WASH
           MOVE WS-ACT-NAME(WS-J) TO WS-ACTION
           MOVE TR-FILLED-QTY TO WS-E-QTY
           MOVE TR-COST-BASIS TO WS-E-BASIS
           MOVE TR-RGL-ST TO WS-E-ST
           MOVE TR-RGL-LT TO WS-E-LT
           MOVE TR-WASH-DISALLOWED TO WS-E-WASH
           MOVE TR-POS-QTY-AFTER TO WS-E-QTY2
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' WS-ACTION ' ' WS-E-QTY ' '
                  WS-E-BASIS ' ' WS-E-ST ' ' WS-E-LT ' ' WS-E-WASH
                  ' ' WS-E-QTY2
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       2000-POSITIONS.
           MOVE 'POSITIONS WITH ACTIVITY TODAY (POSMAST)' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ACCOUNT    SECURITY        TRADE-DATE QTY '
                  '  SETTLED QTY    SHORT QTY    TOTAL BASIS  LOTS '
                  'LAST TRADE'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ POS-FILE INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND PM-LAST-ACTIVITY = RX-BUS-DATE
                   ADD 1 TO WS-POS-CNT
                   MOVE PM-TD-QTY TO WS-E-TDQ
                   MOVE PM-SD-QTY TO WS-E-QTY2
                   MOVE PM-TOTAL-BASIS TO WS-E-BASIS
                   MOVE PM-OPEN-LOT-CNT TO WS-E-LOTS
                   MOVE PM-SHORT-QTY TO WS-E-QTY
                   STRING PM-ACCOUNT-NO ' ' PM-SECURITY-ID ' '
                          WS-E-TDQ ' ' WS-E-QTY2 ' ' WS-E-QTY
                          ' ' WS-E-BASIS ' ' WS-E-LOTS ' '
                          PM-LAST-TRADE-ID
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-IF
           END-PERFORM
           IF WS-POS-CNT = 0
               MOVE '   NONE - NO POSITION ACTIVITY TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       3000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 3
               MOVE WS-AC-CNT(WS-J) TO RP-E-CNT
               MOVE WS-AC-BASIS(WS-J) TO RP-E-AMT
               STRING WS-ACT-NAME(WS-J) '            ' RP-E-CNT
                      ' BASIS ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-T-ST TO RP-E-AMT
           STRING 'REALISED GAIN SHORT TERM  ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-LT TO RP-E-AMT
           STRING 'REALISED GAIN LONG TERM   ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-T-WASH TO RP-E-AMT
           STRING 'WASH SALE DISALLOWED      ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-POS-CNT TO RP-E-CNT
           STRING 'POSITIONS WITH ACTIVITY   ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
