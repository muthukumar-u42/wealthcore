      *================================================================*
      * ORDR8100 - DAILY ORDER TRANSACTION REPORT (ORDER BLOTTER)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JORDRTRN STEP OT010 (DAILY 22:08 ET).                      *
      * EVERY ORDER ENTERED ON THE BUSINESS DATE (TRDMAST, TR-ORDER-   *
      * DATE = BUSINESS DATE) IN ORDER-ID SEQUENCE: ACCOUNT, SIDE,     *
      * SECURITY, ORDER TYPE, QUANTITY, LIMIT, TIF, CHANNEL, CAPACITY, *
      * SOLICITED / DISCRETION FLAGS AND THE STAGE / STATUS THE ORDER  *
      * HAS REACHED BY THE END OF DAY (ORD SA/SR/RT, TRD FILLED, ...). *
      * TOTALS: ORDERS AND QUANTITY BY SIDE, ORDERS BY CHANNEL, BY     *
      * ASSET CLASS AND BY END-OF-DAY STAGE/STATUS.                    *
      * READ : TRDMAST (KSDS, SEQUENTIAL)                              *
      * OUT  : RPTOUT -> WCL.ORD.JORDRTRN.TRNRPT(+1) (133, ASA)        *
      * RULES: ORD-BR-001..051 (REPORTED), WC-NFR-004                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDR8100.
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
       01  WS-CODE                      PIC X(8).
       01  WS-E-QTY                     PIC ZZZ,ZZZ,ZZ9.9999.
       01  WS-E-LIMIT                   PIC ZZZ,ZZ9.9999.
       01  WS-ORD-CNT                   PIC 9(7) VALUE 0.
       01  WS-BUY-CNT                   PIC 9(7) VALUE 0.
       01  WS-SELL-CNT                  PIC 9(7) VALUE 0.
       01  WS-BUY-QTY                   PIC S9(15)V9(4) COMP-3 VALUE 0.
       01  WS-SELL-QTY                  PIC S9(15)V9(4) COMP-3 VALUE 0.
      *> GENERIC TALLIES: 1 CHANNEL, 2 ASSET CLASS, 3 STAGE/STATUS
       01  WS-TALLY.
           05  WS-TG OCCURS 3.
               10  WS-TG-N              PIC S9(4) COMP.
               10  WS-TG-E OCCURS 20.
                   15  WS-TG-CODE       PIC X(8).
                   15  WS-TG-CNT        PIC 9(7).
       01  WS-G                         PIC S9(4) COMP.
       01  WS-TG-LABEL                  PIC X(14).
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'ORDR8100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           INITIALIZE WS-TALLY
           OPEN INPUT TRDMAST-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-TM NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON TRDMAST' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE 'ORD' TO RP-APP
           MOVE 'DAILY ORDER TRANSACTION REPORT (BLOTTER)' TO RP-TITLE
           PERFORM 8000-RPT-OPEN
           PERFORM 1000-ORDERS
           PERFORM 2000-TOTALS
           PERFORM 8090-RPT-CLOSE
           MOVE WS-ORD-CNT TO WS-CTL-COUNT
           CLOSE TRDMAST-FILE REJECT-FILE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ORDERS.
           MOVE 'ORDERS ENTERED ON THE BUSINESS DATE (TRDMAST)'
             TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1
           STRING 'ORDER ID         ACCOUNT    SD SYMBOL     CL OT'
                  '          QUANTITY        LIMIT TIF CH CP S D'
                  ' STAGE/ST TRADE ID'
                  DELIMITED BY SIZE INTO RP-COLHDR1
           MOVE ALL '-' TO RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE 'N' TO WS-IN-EOF
           PERFORM UNTIL WS-IN-EOF = 'Y'
               READ TRDMAST-FILE INTO WC-TRADE-RECORD
                   AT END MOVE 'Y' TO WS-IN-EOF
               END-READ
               IF WS-IN-EOF NOT = 'Y'
                  AND TR-ORDER-DATE = RX-BUS-DATE
                  AND TR-REVERSAL-IND NOT = 'Y'
                   ADD 1 TO WS-READ-CNT WS-ORD-CNT
                   PERFORM 1100-ORDER-LINE
               END-IF
           END-PERFORM
           IF WS-ORD-CNT = 0
               MOVE '   NONE - NO ORDERS ENTERED TODAY' TO RP-TEXT
               PERFORM 8020-RPT-DETAIL
           END-IF.
       1100-ORDER-LINE.
           MOVE TR-ORDER-QTY   TO WS-E-QTY
           MOVE TR-LIMIT-PRICE TO WS-E-LIMIT
           STRING TR-ORDER-ID ' ' TR-ACCOUNT-NO ' ' TR-SIDE ' '
                  TR-SYMBOL ' ' TR-ASSET-CLASS ' ' TR-ORDER-TYPE ' '
                  WS-E-QTY ' ' WS-E-LIMIT ' ' TR-TIF ' ' TR-CHANNEL
                  ' ' TR-CAPACITY '  ' TR-SOLICITED-IND ' '
                  TR-DISCRETION-IND ' ' TR-CURR-STAGE '/'
                  TR-CURR-STATUS '   ' TR-TRADE-ID
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           IF TR-SIDE(1:1) = 'B'
               ADD 1 TO WS-BUY-CNT
               ADD TR-ORDER-QTY TO WS-BUY-QTY
           ELSE
               ADD 1 TO WS-SELL-CNT
               ADD TR-ORDER-QTY TO WS-SELL-QTY
           END-IF
           MOVE 1 TO WS-G
           MOVE TR-CHANNEL TO WS-CODE
           PERFORM 1200-TALLY
           MOVE 2 TO WS-G
           MOVE TR-ASSET-CLASS TO WS-CODE
           PERFORM 1200-TALLY
           MOVE 3 TO WS-G
           MOVE SPACES TO WS-CODE
           STRING TR-CURR-STAGE '/' TR-CURR-STATUS
                  DELIMITED BY SIZE INTO WS-CODE
           PERFORM 1200-TALLY.
       1200-TALLY.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-TG-N(WS-G)
                      OR WS-TG-CODE(WS-G, WS-I) = WS-CODE
               CONTINUE
           END-PERFORM
           IF WS-I > WS-TG-N(WS-G) AND WS-TG-N(WS-G) < 20
               ADD 1 TO WS-TG-N(WS-G)
               MOVE WS-CODE TO WS-TG-CODE(WS-G, WS-I)
               MOVE 0 TO WS-TG-CNT(WS-G, WS-I)
           END-IF
           IF WS-I <= WS-TG-N(WS-G)
               ADD 1 TO WS-TG-CNT(WS-G, WS-I)
           END-IF.
       2000-TOTALS.
           MOVE 'TOTALS' TO RP-SECTION
           MOVE SPACES TO RP-COLHDR1 RP-COLHDR2
           PERFORM 8030-RPT-SECTION
           MOVE WS-ORD-CNT TO RP-E-CNT
           STRING 'ORDERS ENTERED        ' RP-E-CNT
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-BUY-CNT TO RP-E-CNT
           MOVE WS-BUY-QTY TO WS-E-QTY
           STRING '  BUY ORDERS          ' RP-E-CNT '  QUANTITY '
                  WS-E-QTY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           MOVE WS-SELL-CNT TO RP-E-CNT
           MOVE WS-SELL-QTY TO WS-E-QTY
           STRING '  SELL ORDERS         ' RP-E-CNT '  QUANTITY '
                  WS-E-QTY
                  DELIMITED BY SIZE INTO RP-TEXT
           PERFORM 8020-RPT-DETAIL
           PERFORM VARYING WS-G FROM 1 BY 1 UNTIL WS-G > 3
               EVALUATE WS-G
                   WHEN 1 MOVE '  CHANNEL     ' TO WS-TG-LABEL
                   WHEN 2 MOVE '  ASSET CLASS ' TO WS-TG-LABEL
                   WHEN 3 MOVE '  NOW AT      ' TO WS-TG-LABEL
               END-EVALUATE
               PERFORM VARYING WS-I FROM 1 BY 1
                       UNTIL WS-I > WS-TG-N(WS-G)
                   MOVE WS-TG-CNT(WS-G, WS-I) TO RP-E-CNT
                   STRING WS-TG-LABEL WS-TG-CODE(WS-G, WS-I)
                          RP-E-CNT
                          DELIMITED BY SIZE INTO RP-TEXT
                   PERFORM 8020-RPT-DETAIL
               END-PERFORM
           END-PERFORM.
       COPY WCRPTP.
       COPY WCPSTD.
