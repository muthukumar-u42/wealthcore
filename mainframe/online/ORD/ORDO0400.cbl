      *================================================================*
      * ORDO0400 - ORDER BLOTTER (TRANSACTION OE03, MAP ORDM04A)       *
      * LISTS ORDERS 10 PER PAGE THROUGH ORDSP006 (KEYSET PAGING ON    *
      * ORDER ID, NEWEST FIRST). SCOPE A = ONE ACCOUNT, U = ORDERS     *
      * ENTERED BY A USER; STATUS BLANK = ALL, OP = OPEN, OR ONE CODE. *
      * PAGE-START KEYS LIVE IN TS QUEUE 'OE03'+TERMID, ITEM N = THE   *
      * AFTER-KEY OF PAGE N, SO PF7 RE-READS AN EARLIER PAGE EXACTLY   *
      * AS IT WAS STARTED AND PF8 ADVANCES WITH THE PAGE'S NEXT KEY.   *
      * S IN A ROW XCTLS TO OE02 (ORDO0200) WITH THE ORDER ID; COMING  *
      * BACK FROM ORDO0200 RE-SHOWS THE SAME PAGE. CHANGING A FILTER   *
      * RESTARTS AT PAGE 1. PF3 RETURNS TO THE MENU (ORDO0000).        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDO0400.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ORDCOMM.
       COPY ORDM0400.
      *> ROW TABLE OVER THE SYMBOLIC MAP: SEL/LIN PAIRS FROM OFFSET 45,
      *> STRIDE 78 (CHECKED AGAINST BIN/MAPS/ORDM0400.JSON BY THE TEST)
       01  ORDM04-ROWS REDEFINES ORDM04AI.
           05  FILLER                   PIC X(45).
           05  RW-ROW OCCURS 10.
               10  RW-SELL              PIC S9(4) COMP.
               10  RW-SELF              PIC X.
               10  RW-SELI              PIC X(1).
               10  RW-LINL              PIC S9(4) COMP.
               10  RW-LINF              PIC X.
               10  RW-LINI              PIC X(71).
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-QNAME                     PIC X(8).
       01  WS-ITEM                      PIC S9(4) COMP.
       01  WS-KEY                       PIC X(16).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-SEL-ROW                   PIC S9(4) COMP.
       01  WS-SEL-COUNT                 PIC S9(4) COMP.
       01  WS-FILTER-CHANGED            PIC X(1).
       01  WS-NUM                       PIC S9(13)V9(6) COMP-3.
       01  WS-PAGE-ED                   PIC ZZZ9.
       01  WS-COUNT-ED                  PIC Z9.
       01  WS-ROW-IN.
           05  RI-ORDER-ID              PIC X(16).
           05  RI-ACCOUNT               PIC X(10).
           05  RI-SIDE                  PIC X(2).
           05  RI-SECURITY              PIC X(12).
           05  RI-QTY                   PIC X(17).
           05  RI-TYPE                  PIC X(2).
           05  RI-LIMIT                 PIC X(16).
           05  RI-TIF                   PIC X(3).
           05  RI-STATUS                PIC X(2).
           05  RI-ENTERED-BY            PIC X(8).
           05  RI-CREATED               PIC X(12).
       01  WS-ROW-OUT.
           05  RO-ORDER-ID              PIC X(16).
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-SIDE                  PIC X(2).
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-SECURITY              PIC X(12).
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-QTY                   PIC Z(9)9.9999.
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-TYPE                  PIC X(2).
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-LIMIT                 PIC Z(4)9.999999.
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-STATUS                PIC X(2).
           05  FILLER                   PIC X     VALUE SPACE.
           05  RO-TIF                   PIC X(3).
      *> ORDSP006 PARAMETER LIST
       01  SP-REQUEST-ID                PIC X(36) VALUE SPACES.
       01  SP-SCOPE                     PIC X(1).
       01  SP-SCOPE-VALUE               PIC X(10).
       01  SP-STATUS-FILTER             PIC X(2).
       01  SP-AFTER-KEY                 PIC X(16).
       01  SP-PAGE-SIZE                 PIC S9(3)
                                        SIGN LEADING SEPARATE VALUE 10.
       01  SP-COUNT                     PIC S9(3)
                                        SIGN LEADING SEPARATE.
       01  SP-MORE                      PIC X(1).
       01  SP-NEXT-KEY                  PIC X(16).
       01  SP-ROWS.
           05  SP-ROW OCCURS 20         PIC X(100).
       01  SP-RESULT-CODE               PIC X(4).
       01  SP-RESULT-MSG                PIC X(200).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           STRING 'OE03' EIBTRMID DELIMITED BY SIZE INTO WS-QNAME
           IF EIBCALEN = 0
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               PERFORM 1000-START-BROWSE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
               IF NOT OC-VALID
                   EXEC CICS ABEND ABCODE('OCA1') END-EXEC
               END-IF
               EVALUATE OC-FROM-PGM
                 WHEN 'ORDO0400'
                   PERFORM 2000-PROCESS-KEY
                 WHEN 'ORDO0200'
      *>           BACK FROM THE DETAIL SCREEN: SAME PAGE, FRESH DATA
                   PERFORM 3100-REREAD-PAGE
                 WHEN OTHER
      *>           FROM THE MENU: SCOPE FOLLOWS THE MENU'S ACCOUNT
                   MOVE SPACES TO OC-SCOPE OC-STATUS-FILTER
                   PERFORM 1000-START-BROWSE
               END-EVALUATE
           END-IF
           MOVE 'ORDO0400' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE03')
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
           END-EXEC.

      *----------------------------------------------------------------*
      * NEW BROWSE: DEFAULT SCOPE, PAGE 1, FRESH PAGE-KEY QUEUE        *
      *----------------------------------------------------------------*
       1000-START-BROWSE.
           IF OC-SCOPE = SPACES
               IF OC-ACCOUNT NOT = SPACES
                   MOVE 'A' TO OC-SCOPE
                   MOVE OC-ACCOUNT TO OC-SCOPE-VALUE
               ELSE
                   MOVE 'U' TO OC-SCOPE
                   MOVE WS-USERID TO OC-SCOPE-VALUE
               END-IF
           END-IF
           PERFORM 1100-RESET-PAGES
           PERFORM 3000-FETCH-PAGE
           PERFORM 4000-SEND.

       1100-RESET-PAGES.
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
           END-EXEC
           MOVE SPACES TO WS-KEY
           EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                LENGTH(16) ITEM(WS-ITEM) END-EXEC
           MOVE 1 TO OC-PAGE OC-TSQ-ITEMS
           MOVE SPACES TO SP-AFTER-KEY.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
               END-EXEC
               MOVE 'ORDO0400' TO OC-FROM-PGM
               EXEC CICS XCTL PROGRAM('ORDO0000')
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF8
               IF OC-MORE NOT = 'Y'
                   MOVE 'NO MORE ORDERS' TO OC-MSG
                   PERFORM 3100-REREAD-PAGE
               ELSE
                   PERFORM 2200-NEXT-PAGE
               END-IF
             WHEN DFHPF7
               IF OC-PAGE NOT > 1
                   MOVE 'ALREADY AT THE FIRST PAGE' TO OC-MSG
                   PERFORM 3100-REREAD-PAGE
               ELSE
                   SUBTRACT 1 FROM OC-PAGE
                   PERFORM 3100-REREAD-PAGE
               END-IF
             WHEN DFHCLEAR
               PERFORM 1100-RESET-PAGES
               PERFORM 3000-FETCH-PAGE
               PERFORM 4000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF3 PF7 PF8' TO OC-MSG
               PERFORM 3100-REREAD-PAGE
           END-EVALUATE.

       2100-ENTER.
           EXEC CICS RECEIVE MAP('ORDM04A') MAPSET('ORDM0400')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               PERFORM 3100-REREAD-PAGE
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-FILTER-CHANGED
           IF SCOPEL > 0
               MOVE FUNCTION UPPER-CASE(SCOPEI) TO OC-SCOPE
               MOVE 'Y' TO WS-FILTER-CHANGED
           END-IF
           IF SCVALL > 0
               MOVE FUNCTION UPPER-CASE(SCVALI) TO OC-SCOPE-VALUE
               MOVE 'Y' TO WS-FILTER-CHANGED
           END-IF
           IF STATL > 0
               MOVE FUNCTION UPPER-CASE(STATI) TO OC-STATUS-FILTER
               MOVE 'Y' TO WS-FILTER-CHANGED
           END-IF
           IF WS-FILTER-CHANGED = 'Y'
               IF OC-SCOPE NOT = 'A' AND OC-SCOPE NOT = 'U'
                   MOVE 'SCOPE MUST BE A (ACCOUNT) OR U (USER)'
                        TO OC-MSG
                   PERFORM 3100-REREAD-PAGE
                   EXIT PARAGRAPH
               END-IF
               IF OC-SCOPE-VALUE = SPACES
                   MOVE 'ENTER THE ACCOUNT OR USER ID' TO OC-MSG
                   PERFORM 3100-REREAD-PAGE
                   EXIT PARAGRAPH
               END-IF
               PERFORM 1100-RESET-PAGES
               PERFORM 3000-FETCH-PAGE
               PERFORM 4000-SEND
               EXIT PARAGRAPH
           END-IF
           PERFORM 2300-SELECTION.

      *> PF8: PAGE N+1 STARTS AFTER THIS PAGE'S NEXT KEY (OC-LAST-KEY)
       2200-NEXT-PAGE.
           ADD 1 TO OC-PAGE
           MOVE OC-LAST-KEY(1:16) TO WS-KEY
           IF OC-PAGE > OC-TSQ-ITEMS
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    LENGTH(16) ITEM(WS-ITEM) END-EXEC
               MOVE WS-ITEM TO OC-TSQ-ITEMS
           ELSE
               MOVE OC-PAGE TO WS-ITEM
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    LENGTH(16) ITEM(WS-ITEM) REWRITE END-EXEC
           END-IF
           MOVE WS-KEY TO SP-AFTER-KEY
           PERFORM 3000-FETCH-PAGE
           PERFORM 4000-SEND.

      *> EXACTLY ONE ROW MAY BE SELECTED, AND ONLY WITH S
       2300-SELECTION.
           MOVE 0 TO WS-SEL-ROW WS-SEL-COUNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
               IF RW-SELL(WS-I) > 0 AND RW-SELI(WS-I) NOT = SPACE
                   ADD 1 TO WS-SEL-COUNT
                   MOVE WS-I TO WS-SEL-ROW
               END-IF
           END-PERFORM
           EVALUATE TRUE
             WHEN WS-SEL-COUNT = 0
               MOVE 'TYPE S NEXT TO AN ORDER, OR CHANGE THE FILTER'
                    TO OC-MSG
             WHEN WS-SEL-COUNT > 1
               MOVE 'SELECT ONE ORDER AT A TIME' TO OC-MSG
             WHEN FUNCTION UPPER-CASE(RW-SELI(WS-SEL-ROW)) NOT = 'S'
               MOVE 'ONLY S (SELECT) IS VALID' TO OC-MSG
             WHEN OC-LIST-ID(WS-SEL-ROW) = SPACES
               MOVE 'NO ORDER ON THAT LINE' TO OC-MSG
             WHEN OTHER
               MOVE OC-LIST-ID(WS-SEL-ROW) TO OC-ORDER-ID
               MOVE 'ORDO0400' TO OC-FROM-PGM OC-RETURN-PGM
               EXEC CICS XCTL PROGRAM('ORDO0200')
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA)
                    RESP(WS-RESP) END-EXEC
               MOVE 'ORDER DETAIL (ORDO0200) IS NOT INSTALLED'
                    TO OC-MSG
           END-EVALUATE
           PERFORM 3100-REREAD-PAGE.

      *----------------------------------------------------------------*
      * DATA: ORDSP006 PAGE INTO THE ROW TABLE + OC-LIST-ID            *
      *----------------------------------------------------------------*
       3000-FETCH-PAGE.
           MOVE OC-SCOPE TO SP-SCOPE
           MOVE OC-SCOPE-VALUE TO SP-SCOPE-VALUE
           MOVE OC-STATUS-FILTER TO SP-STATUS-FILTER
           MOVE SPACES TO SP-ROWS SP-RESULT-MSG SP-NEXT-KEY
           MOVE 0 TO SP-COUNT
           CALL 'ORDSP006' USING SP-REQUEST-ID SP-SCOPE SP-SCOPE-VALUE
                SP-STATUS-FILTER SP-AFTER-KEY SP-PAGE-SIZE SP-COUNT
                SP-MORE SP-NEXT-KEY SP-ROWS SP-RESULT-CODE
                SP-RESULT-MSG
           END-CALL
           MOVE SPACES TO OC-LIST-ID(1) OC-LIST-ID(2) OC-LIST-ID(3)
                          OC-LIST-ID(4) OC-LIST-ID(5) OC-LIST-ID(6)
                          OC-LIST-ID(7) OC-LIST-ID(8) OC-LIST-ID(9)
                          OC-LIST-ID(10)
           IF SP-RESULT-CODE NOT = '0000'
               STRING SP-RESULT-CODE ' ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
               MOVE 0 TO SP-COUNT
               MOVE 'N' TO OC-MORE
               EXIT PARAGRAPH
           END-IF
           MOVE SP-MORE TO OC-MORE
           MOVE SP-NEXT-KEY TO OC-LAST-KEY(1:16)
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > SP-COUNT OR WS-I > 10
               MOVE SP-ROW(WS-I) TO WS-ROW-IN
               MOVE RI-ORDER-ID TO OC-LIST-ID(WS-I)
           END-PERFORM
           IF SP-COUNT = 0 AND OC-MSG = SPACES
               MOVE 'NO ORDERS MATCH THE FILTER' TO OC-MSG
           END-IF.

      *> PAGE OC-PAGE AGAIN FROM ITS SAVED START KEY (TS ITEM OC-PAGE)
       3100-REREAD-PAGE.
           MOVE OC-PAGE TO WS-ITEM
           EXEC CICS READQ TS QUEUE(WS-QNAME) INTO(WS-KEY)
                LENGTH(16) ITEM(WS-ITEM) RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
      *>       QUEUE LOST (NEW TERMINAL SESSION): START OVER
               PERFORM 1100-RESET-PAGES
           ELSE
               MOVE WS-KEY TO SP-AFTER-KEY
           END-IF
           PERFORM 3000-FETCH-PAGE
           PERFORM 4000-SEND.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       4000-SEND.
           MOVE LOW-VALUES TO ORDM04AO
           MOVE WS-USERID TO USERIDO
           MOVE OC-SCOPE TO SCOPEO
           MOVE OC-SCOPE-VALUE TO SCVALO
           MOVE OC-STATUS-FILTER TO STATO
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > SP-COUNT OR WS-I > 10
               MOVE SP-ROW(WS-I) TO WS-ROW-IN
               MOVE RI-ORDER-ID TO RO-ORDER-ID
               MOVE RI-SIDE TO RO-SIDE
               MOVE RI-SECURITY TO RO-SECURITY
               COMPUTE WS-NUM = FUNCTION NUMVAL(RI-QTY)
               MOVE WS-NUM TO RO-QTY
               MOVE RI-TYPE TO RO-TYPE
               COMPUTE WS-NUM = FUNCTION NUMVAL(RI-LIMIT)
               MOVE WS-NUM TO RO-LIMIT
               IF WS-NUM = 0
                   MOVE ZERO TO RO-LIMIT
               END-IF
               MOVE RI-STATUS TO RO-STATUS
               MOVE RI-TIF TO RO-TIF
               MOVE WS-ROW-OUT TO RW-LINI(WS-I)
           END-PERFORM
      *>   NO SELECTION FIELD ON AN EMPTY LINE
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 10
               IF OC-LIST-ID(WS-I) = SPACES
                   MOVE DFHBMPRO TO RW-SELF(WS-I)
               END-IF
           END-PERFORM
           MOVE OC-PAGE TO WS-PAGE-ED
           MOVE SP-COUNT TO WS-COUNT-ED
           STRING 'PAGE ' WS-PAGE-ED '  ROWS ' WS-COUNT-ED
                  DELIMITED BY SIZE INTO PAGEO
           IF OC-MORE = 'Y'
               MOVE '  MORE...' TO PAGEO(20:9)
           END-IF
           MOVE OC-MSG TO MSGO
           MOVE SPACES TO OC-MSG
           EXEC CICS SEND MAP('ORDM04A') MAPSET('ORDM0400') ERASE
           END-EXEC.
