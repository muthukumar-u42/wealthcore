      *================================================================*
      * STLR8100 - DAILY SETTLEMENT TRANSACTION REPORT                 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JSTLRTRN STEP SL010 (DAILY 22:22 ET).                      *
      * ONE LINE PER SETTLEMENT EVENT STAMPED ON TRDMAST ON THE        *
      * BUSINESS DATE (AUDIT TRAIL STAGE STL):                         *
      *   IS INSTRUCTION BUILT (STLB1100)   ST SETTLED (STLB3100)      *
      *   FD FAILED TO DELIVER (STLB3100)   BI BOUGHT IN (STLB5400)    *
      * WITH THE INSTRUCTION ID, METHOD (CNS / DVP / FED), CONTRA,     *
      * CONTRACTUAL AND ACTUAL SETTLE DATES AND THE NET AMOUNT.        *
      * TOTALS BY EVENT AND BY METHOD, AND CASH TO PAY (BUYS) / TO     *
      * RECEIVE (SELLS) ON TODAY'S SETTLEMENTS.                        *
      * READ : TRDMAST (KSDS, SEQUENTIAL)                              *
      * OUT  : RPTOUT -> WCL.STL.JSTLRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: STL-BR-001..041 (REPORTED), WC-NFR-004                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. STLR8100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT TRDMAST-FILE ASSIGN TO TRDMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS TMF-KEY FILE STATUS IS WS-FS-TM.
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
       FD  RPT-FILE RECORDING MODE F.
       01  RPT-REC                      PIC X(133).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY WCRPTWS.
       01  WS-FS-TM                     PIC X(2).
       01  WS-IN-EOF                    PIC X(1).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-EVENT                     PIC X(12).
       01  WS-E-QTY                     PIC Z,ZZZ,ZZ9.99.
       01  WS-E-NET                     PIC ---,---,--9.99.
      *> EVENTS 1 IS  2 ST  3 FD  4 BI
       01  WS-EV-TOT.
           05  WS-EV OCCURS 4.
               10  WS-EV-CNT            PIC 9(7) VALUE 0.
               10  WS-EV-NET            PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-EV-NAMES                  PIC X(48) VALUE
           'INSTRUCTED  SETTLED     FAILED (FD) BOUGHT IN   '.
       01  WS-EV-NAME REDEFINES WS-EV-NAMES PIC X(12) OCCURS 4.
       01  WS-MT.
           05  WS-MT-N                  PIC S9(4) COMP VALUE 0.
           05  WS-MT-E OCCURS 6.
               10  WS-MT-CODE           PIC X(4).
               10  WS-MT-CNT            PIC 9(7).
               10  WS-MT-NET            PIC S9(15)V99 COMP-3.
       01  WS-CASH.
           05  WS-PAY                   PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-RCV                   PIC S9(15)V99 COMP-3 VALUE 0.
           05  WS-EVT-CNT               PIC 9(7) VALUE 0.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'STLR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'STL' TO RP-APP
           MOVE 'DAILY SETTLEMENT TRANSACTION REPORT' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-EVENTS
           PERFORM 2000-TOTALS
           PERFORM 8090-RPT-CLOSE
           MOVE WS-EVT-CNT TO WS-CTL-COUNT
           MOVE WS-EV-NET(2) TO WS-CTL-AMOUNT
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-EVENTS.
           MOVE 'SETTLEMENT EVENTS STAMPED TODAY (TRDMAST AUDIT TRAIL)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'TRADE ID             ACCOUNT    SD SYMBOL   '
                  'EVENT        INSTRUCTION      MTHD CONTRA   '
                  'SETTLE   ACTUAL           NET'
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
                       IF TR-AUD-STAGE(WS-I) = 'STL'
                          AND TR-AUD-BUS-DATE(WS-I) = RX-BUS-DATE
                           PERFORM 1100-EVENT-LINE
                       END-IF
                   END-PERFORM
               END-IF
           END-PERFORM
           IF WS-EVT-CNT = 0
               MOVE '   NONE - NO SETTLEMENT EVENTS TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-EVENT-LINE.
           EVALUATE TR-AUD-STATUS(WS-I)
               WHEN 'IS'  MOVE 1 TO WS-J
               WHEN 'ST'  MOVE 2 TO WS-J
               WHEN 'FD'  MOVE 3 TO WS-J
               WHEN 'BI'  MOVE 4 TO WS-J
               WHEN OTHER MOVE 0 TO WS-J
           END-EVALUATE
           IF WS-J = 0
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO WS-EVT-CNT
           MOVE WS-EV-NAME(WS-J) TO WS-EVENT
           ADD 1 TO WS-EV-CNT(WS-J)
           ADD TR-NET-AMOUNT TO WS-EV-NET(WS-J)
           MOVE TR-NET-AMOUNT TO WS-E-NET
           STRING TR-TRADE-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL(1:8) ' ' WS-EVENT ' ' TR-STL-INSTR-ID ' '
                  TR-SETTLE-METHOD ' ' TR-CONTRA-ID ' '
                  TR-SETTLE-DATE ' ' TR-ACT-SETTLE-DATE ' ' WS-E-NET
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
      *>   METHOD TOTALS AND CASH ARE ON INSTRUCTIONS / SETTLEMENTS
           IF WS-J = 1
               PERFORM 1200-METHOD
           END-IF
           IF WS-J = 2
               IF TR-SIDE(1:1) = 'B'
                   ADD TR-NET-AMOUNT TO WS-PAY
               ELSE
                   ADD TR-NET-AMOUNT TO WS-RCV
               END-IF
           END-IF.
       1200-METHOD.
           PERFORM VARYING WS-K FROM 1 BY 1
                   UNTIL WS-K > WS-MT-N
                      OR WS-MT-CODE(WS-K) = TR-SETTLE-METHOD
               CONTINUE
           END-PERFORM
           IF WS-K > WS-MT-N AND WS-MT-N < 6
               ADD 1 TO WS-MT-N
               MOVE TR-SETTLE-METHOD TO WS-MT-CODE(WS-K)
               MOVE 0 TO WS-MT-CNT(WS-K) WS-MT-NET(WS-K)
           END-IF
           IF WS-K <= WS-MT-N
               ADD 1 TO WS-MT-CNT(WS-K)
               ADD TR-NET-AMOUNT TO WS-MT-NET(WS-K)
           END-IF.
       2000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > 4
               MOVE WS-EV-CNT(WS-J) TO RP-E-CNT
               MOVE WS-EV-NET(WS-J) TO RP-E-AMT
               STRING WS-EV-NAME(WS-J) '            ' RP-E-CNT
                      ' NET ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-MT-N
               MOVE WS-MT-CNT(WS-J) TO RP-E-CNT
               MOVE WS-MT-NET(WS-J) TO RP-E-AMT
               STRING '  INSTRUCTED VIA ' WS-MT-CODE(WS-J) '   '
                      RP-E-CNT ' NET ' RP-E-AMT
                      DELIMITED BY SIZE INTO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-PERFORM
           MOVE WS-PAY TO RP-E-AMT
           STRING 'SETTLED BUYS - CASH PAID  ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-RCV TO RP-E-AMT
           STRING 'SETTLED SELLS - CASH RECD ' RP-E-AMT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL.
       COPY WCRPTP.
       COPY WCPSTD.
