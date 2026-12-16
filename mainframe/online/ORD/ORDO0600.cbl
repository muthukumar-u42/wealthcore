      *================================================================*
      * ORDO0600 - SUITABILITY WARNING ACKNOWLEDGEMENT (MAP ORDM06A)   *
      * REACHED FROM MENU OPTION 4, FROM A HELD TICKET (PF6) AND FROM  *
      * THE ORDER DETAIL (PF6).                                        *
      * LIST   NO ORDER IN CONTEXT: THE ORDERS HELD FOR ACKNOWLEDGEMENT*
      *        (SUIT_RESULT WH, STATUS NW), NEWEST FIRST, 8 PER PAGE,  *
      *        OF THE CONTEXT ACCOUNT OR ELSE ENTERED BY THE USER.     *
      *        S ON A ROW -> ITS WARNINGS. ENTER WITH AN ORDER ID ->   *
      *        THAT ORDER'S WARNINGS. PF7 / PF8 PAGE (KEYSET ON THE    *
      *        ORDER ID, PAGE KEYS IN TS QUEUE OE06 + TERMINAL).       *
      * DETAIL THE ORDER'S SUITABILITY WARNINGS (ORD_CHECK_RESULT):    *
      *        A ON ONE OPEN WARNING ACKNOWLEDGES IT, PF5 ACKNOWLEDGES *
      *        ALL OPEN WARNINGS (RULE 'ALL'), BOTH THROUGH ORDSP007:  *
      *        UNSOLICITED -> CLIENT ACK (C), SOLICITED -> ADVISOR     *
      *        RATIONALE (R, TEXT REQUIRED). WHEN THE LAST WARNING IS  *
      *        ACKNOWLEDGED THE ORDER BECOMES WA AND MAY BE ROUTED.    *
      *        PF4 / ENTER WITH A BLANK ORDER ID -> BACK TO THE LIST.  *
      * PF2 ORDER DETAIL (OE02), PF3 RETURN TO OC-RETURN-PGM.          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDO0600.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION
       01  WS-X-HELD-DECL EXTERNAL      PIC X(1).
       01  WS-X-WARN-DECL EXTERNAL      PIC X(1).
       COPY ORDCOMM.
       COPY ORDM0600.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-MSG2                      PIC X(79) VALUE SPACES.
       01  WS-MODE                      PIC X(1)  VALUE 'L'.
           88  WS-LIST                            VALUE 'L'.
           88  WS-DETAIL                          VALUE 'D'.
       01  WS-SQL-OK                    PIC X(1)  VALUE 'Y'.
       01  WS-DB-ERR                    PIC X(79) VALUE SPACES.
      *> HELD-ORDER LIST
       01  WS-L-N                       PIC 9(2) VALUE 0.
       01  WS-L-MORE                    PIC X(1) VALUE 'N'.
       01  WS-L-FETCHED                 PIC 9(2) VALUE 0.
       01  WS-L-EOF                     PIC X(1) VALUE 'N'.
       01  WS-L-ID OCCURS 8             PIC X(16).
       01  WS-L-TAB.
           05  WS-L-ROW OCCURS 8.
               10  LT-ORDER-ID          PIC X(16).
               10  LT-ACCOUNT           PIC X(10).
               10  LT-SIDE              PIC X(2).
               10  LT-SECURITY          PIC X(12).
               10  LT-QTY               PIC S9(13)V9(4) COMP-3.
               10  LT-SOLICITED         PIC X(1).
               10  LT-ENTERED-BY        PIC X(8).
               10  LT-WARN              PIC 9(3).
       01  WS-SCOPE                     PIC X(1).
       01  WS-SCOPE-VALUE               PIC X(10).
       01  WS-AFTER                     PIC X(16).
       01  WS-QNAME                     PIC X(8).
       01  WS-KEY                       PIC X(16).
       01  WS-ITEM                      PIC S9(4) COMP.
       01  WS-PAGE-ED                   PIC Z9.
      *> ORDER + WARNINGS
       01  WS-FOUND                     PIC X(1) VALUE 'N'.
       01  WS-O-STATUS                  PIC X(2).
       01  WS-O-ACCOUNT                 PIC X(10).
       01  WS-O-SOLICITED               PIC X(1).
       01  WS-O-SUIT                    PIC X(2).
       01  WS-W-N                       PIC 9(2) VALUE 0.
       01  WS-W-OPEN                    PIC 9(2) VALUE 0.
       01  WS-W-EOF                     PIC X(1) VALUE 'N'.
       01  WS-W-RULE OCCURS 8           PIC X(10).
       01  WS-W-TAB.
           05  WS-W-ROW OCCURS 8.
               10  WT-RULE              PIC X(10).
               10  WT-RESULT            PIC X(2).
               10  WT-VALUE             PIC S9(13)V99 COMP-3.
               10  WT-VALUE-NULL        PIC S9(4) COMP.
               10  WT-THRESHOLD         PIC X(40).
               10  WT-ACK-TYPE          PIC X(1).
               10  WT-ACK-BY            PIC X(8).
               10  WT-ACKED             PIC X(1).
       01  WS-SEL                       PIC X(1).
       01  WS-SEL-N                     PIC 9(2).
       01  WS-SEL-CNT                   PIC 9(2).
       01  WS-I                         PIC 9(2).
       01  WS-NXT                       PIC 9(2).
       01  WS-ACK-TYPE                  PIC X(1).
       01  WS-ACK-TEXT                  PIC X(120).
       01  WS-IN-ORDER                  PIC X(16).
       01  WS-LINE.
           05  LN-ORDER-ID              PIC X(16).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-ACCOUNT               PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-SIDE                  PIC X(2).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-SECURITY              PIC X(12).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-QTY                   PIC Z(7)9.9999.
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  LN-SOLICITED             PIC X(1).
           05  FILLER                   PIC X(3) VALUE SPACES.
           05  LN-ENTERED-BY            PIC X(8).
           05  FILLER                   PIC X(2) VALUE SPACES.
           05  LN-WARN                  PIC Z9.
       01  WS-WLINE.
           05  WL-RULE                  PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  WL-RESULT                PIC X(2).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  WL-VALUE                 PIC X(13).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  WL-THRESHOLD             PIC X(38).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  WL-ACK                   PIC X(10).
       01  WS-QTY-ED                    PIC Z(8)9.9999.
       01  WS-F-ORDER-ID                PIC X(16).
       01  WS-F-ACCOUNT                 PIC X(10).
       01  WS-F-SIDE                    PIC X(2).
       01  WS-F-SECURITY                PIC X(12).
       01  WS-F-QTY                     PIC S9(13)V9(4) COMP-3.
       01  WS-F-SOLICITED               PIC X(1).
       01  WS-F-ENTERED-BY              PIC X(8).
       01  WS-F-WARN                    PIC S9(9) COMP-3.
       01  WS-G-RULE                    PIC X(10).
       01  WS-G-RESULT                  PIC X(2).
       01  WS-G-VALUE                   PIC S9(13)V99 COMP-3.
       01  WS-G-VALUE-NULL              PIC S9(4) COMP.
       01  WS-G-THRESHOLD               PIC X(40).
       01  WS-G-ACK-TYPE                PIC X(1).
       01  WS-G-ACK-BY                  PIC X(8).
       01  WS-G-ACKED                   PIC X(1).
       01  WS-G-ACK-TS                  PIC X(26).
       01  WS-VAL-ED                    PIC -(9)9.99.
       01  WS-PAGE-TXT                  PIC X(40).
      *> ORDSP007 PARAMETERS
       01  A-REQUEST-ID                 PIC X(36).
       01  A-RULE                       PIC X(10).
       01  A-REMAINING                  PIC S9(4)
                                        SIGN LEADING SEPARATE.
       01  A-SUIT                       PIC X(2).
       01  SP-RESULT-CODE               PIC X(4).
       01  SP-RESULT-MSG                PIC X(200).
       01  WS-DB-CODE                   PIC X(4) VALUE SPACES.
       01  WS-DB-MSG                    PIC X(200) VALUE SPACES.
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           MOVE SPACES TO WS-QNAME
           STRING 'OE06' EIBTRMID DELIMITED BY SIZE INTO WS-QNAME
           IF EIBCALEN = 0
      *>       TYPED DIRECTLY: START AT THE HELD-ORDER LIST
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               MOVE 'ORDO0000' TO OC-RETURN-PGM
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
               IF NOT OC-VALID
                   EXEC CICS ABEND ABCODE('OCA1') END-EXEC
               END-IF
           END-IF
           IF OC-RETURN-PGM = SPACES OR OC-RETURN-PGM = 'ORDO0600'
               MOVE 'ORDO0000' TO OC-RETURN-PGM
           END-IF
           IF OC-FROM-PGM NOT = 'ORDO0600'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ORDO0600' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE06')
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
           END-EXEC.

       1100-FIRST-ENTRY.
           MOVE SPACES TO OC-STATE OC-FIRST-KEY OC-LAST-KEY
           MOVE 0 TO OC-PAGE OC-TSQ-ITEMS
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP) END-EXEC
           IF OC-ORDER-ID = SPACES
               PERFORM 3000-LIST-FIRST
           ELSE
               MOVE 'D' TO WS-MODE
               PERFORM 4000-READ-WARNINGS
           END-IF
           PERFORM 5000-SEND.

      *----------------------------------------------------------------*
      * KEYS                                                           *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           IF OC-STATE = 'L'
               MOVE 'L' TO WS-MODE
           ELSE
               MOVE 'D' TO WS-MODE
           END-IF
           EVALUATE EIBAID
             WHEN DFHPF3
               EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP)
               END-EXEC
               MOVE SPACES TO OC-STATE
               MOVE 'ORDO0600' TO OC-FROM-PGM
               EXEC CICS XCTL PROGRAM(OC-RETURN-PGM)
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF5
               EXEC CICS RECEIVE MAP('ORDM06A') MAPSET('ORDM0600')
                    RESP(WS-RESP) END-EXEC
               IF WS-DETAIL
                   PERFORM 6000-ACK-ALL
               ELSE
                   MOVE 'PF5 ACKNOWLEDGES ALL WARNINGS OF ONE ORDER'
                        TO OC-MSG
               END-IF
               PERFORM 4900-REFRESH
               PERFORM 5000-SEND
             WHEN DFHPF4
               IF WS-DETAIL
                   MOVE SPACES TO OC-ORDER-ID
                   PERFORM 3000-LIST-FIRST
               ELSE
                   MOVE 'ALREADY ON THE HELD-ORDER LIST' TO OC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF2
               IF OC-ORDER-ID = SPACES
                   MOVE 'PF2 NEEDS AN ORDER - SELECT ONE FIRST'
                        TO OC-MSG
                   PERFORM 4900-REFRESH
                   PERFORM 5000-SEND
               ELSE
                   MOVE 'ORDO0600' TO OC-FROM-PGM OC-RETURN-PGM
                   MOVE SPACES TO OC-STATE
                   EXEC CICS XCTL PROGRAM('ORDO0200')
                        COMMAREA(ORD-COMMAREA)
                        LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
               END-IF
             WHEN DFHPF8
               PERFORM 3200-LIST-NEXT
               PERFORM 5000-SEND
             WHEN DFHPF7
               PERFORM 3300-LIST-PREV
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF4 PF5 PF7 PF8'
                    TO OC-MSG
               PERFORM 4900-REFRESH
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           MOVE SPACES TO WS-IN-ORDER
           EXEC CICS RECEIVE MAP('ORDM06A') MAPSET('ORDM0600')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0 AND ORDIDL > 0
               MOVE FUNCTION UPPER-CASE(ORDIDI) TO WS-IN-ORDER
           END-IF
           IF WS-LIST
               PERFORM 2200-LIST-SELECT
           ELSE
               IF WS-RESP = 0 AND ORDIDL > 0
                  AND WS-IN-ORDER NOT = OC-ORDER-ID
                   IF WS-IN-ORDER = SPACES
                       PERFORM 3000-LIST-FIRST
                   ELSE
                       MOVE WS-IN-ORDER TO OC-ORDER-ID
                       PERFORM 4000-READ-WARNINGS
                   END-IF
               ELSE
                   PERFORM 6100-ACK-SELECTED
               END-IF
           END-IF
           PERFORM 5000-SEND.

      *> LIST: S ON ONE ROW, OR AN ORDER ID TYPED
       2200-LIST-SELECT.
           PERFORM 3100-LIST-PAGE
           MOVE 0 TO WS-SEL-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               MOVE SPACES TO WS-SEL
               EVALUATE WS-I
                 WHEN 1 IF SEL01L > 0 MOVE SEL01I TO WS-SEL END-IF
                 WHEN 2 IF SEL02L > 0 MOVE SEL02I TO WS-SEL END-IF
                 WHEN 3 IF SEL03L > 0 MOVE SEL03I TO WS-SEL END-IF
                 WHEN 4 IF SEL04L > 0 MOVE SEL04I TO WS-SEL END-IF
                 WHEN 5 IF SEL05L > 0 MOVE SEL05I TO WS-SEL END-IF
                 WHEN 6 IF SEL06L > 0 MOVE SEL06I TO WS-SEL END-IF
                 WHEN 7 IF SEL07L > 0 MOVE SEL07I TO WS-SEL END-IF
                 WHEN 8 IF SEL08L > 0 MOVE SEL08I TO WS-SEL END-IF
               END-EVALUATE
               IF WS-SEL NOT = SPACES
                   MOVE FUNCTION UPPER-CASE(WS-SEL) TO WS-SEL
                   IF WS-SEL NOT = 'S'
                       MOVE 'ONLY S (SELECT) IS VALID' TO OC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-L-N
                       MOVE 'NO ORDER ON THAT LINE' TO OC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   ADD 1 TO WS-SEL-CNT
                   MOVE WS-I TO WS-SEL-N
               END-IF
           END-PERFORM
           EVALUATE TRUE
             WHEN OC-MSG NOT = SPACES
               CONTINUE
             WHEN WS-SEL-CNT > 1
               MOVE 'SELECT ONE ORDER AT A TIME' TO OC-MSG
             WHEN WS-SEL-CNT = 1
               MOVE WS-L-ID(WS-SEL-N) TO OC-ORDER-ID
               MOVE 'D' TO WS-MODE
               PERFORM 4000-READ-WARNINGS
             WHEN WS-IN-ORDER NOT = SPACES
               MOVE WS-IN-ORDER TO OC-ORDER-ID
               MOVE 'D' TO WS-MODE
               PERFORM 4000-READ-WARNINGS
             WHEN OTHER
               CONTINUE
           END-EVALUATE.

      *----------------------------------------------------------------*
      * HELD-ORDER LIST (KEYSET PAGES OF 8)                            *
      *----------------------------------------------------------------*
       3000-LIST-FIRST.
           MOVE 'L' TO WS-MODE
           EXEC CICS DELETEQ TS QUEUE(WS-QNAME) RESP(WS-RESP) END-EXEC
           MOVE SPACES TO WS-KEY
           EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                RESP(WS-RESP) END-EXEC
           MOVE 1 TO OC-PAGE OC-TSQ-ITEMS
           PERFORM 3100-LIST-PAGE
           IF WS-L-N = 0 AND OC-MSG = SPACES
               MOVE 'NO ORDERS HELD FOR ACKNOWLEDGEMENT' TO OC-MSG
           END-IF.

       3100-LIST-PAGE.
           MOVE 'L' TO WS-MODE
           IF OC-ACCOUNT NOT = SPACES
               MOVE 'A' TO WS-SCOPE
               MOVE OC-ACCOUNT TO WS-SCOPE-VALUE
           ELSE
               MOVE 'U' TO WS-SCOPE
               MOVE WS-USERID TO WS-SCOPE-VALUE
           END-IF
           MOVE SPACES TO WS-AFTER
           IF OC-PAGE > 1
               MOVE OC-PAGE TO WS-ITEM
               EXEC CICS READQ TS QUEUE(WS-QNAME) INTO(WS-KEY)
                    ITEM(WS-ITEM) RESP(WS-RESP) END-EXEC
               IF WS-RESP = 0
                   MOVE WS-KEY TO WS-AFTER
               END-IF
           END-IF
           PERFORM 8000-CONNECT
           MOVE 0 TO WS-L-N WS-L-FETCHED
           MOVE 'N' TO WS-L-EOF WS-L-MORE
           IF WS-SQL-OK = 'Y'
               PERFORM 8100-DECLARE-LIST
               EXEC SQL OPEN CHELD END-EXEC
               PERFORM UNTIL WS-L-EOF = 'Y' OR WS-SQL-OK = 'N'
                   PERFORM 8200-FETCH-LIST
               END-PERFORM
               EXEC SQL CLOSE CHELD END-EXEC
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
           END-IF

       3200-LIST-NEXT.
           IF WS-DETAIL
               MOVE 'PAGING APPLIES TO THE HELD-ORDER LIST' TO OC-MSG
               PERFORM 4900-REFRESH
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-LIST-PAGE
           IF WS-L-MORE = 'N'
               MOVE 'NO MORE HELD ORDERS' TO OC-MSG
               EXIT PARAGRAPH
           END-IF
           ADD 1 TO OC-PAGE
           MOVE WS-L-ID(WS-L-N) TO WS-KEY
           IF OC-PAGE > OC-TSQ-ITEMS
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    RESP(WS-RESP) END-EXEC
               MOVE OC-PAGE TO OC-TSQ-ITEMS
           ELSE
               MOVE OC-PAGE TO WS-ITEM
               EXEC CICS WRITEQ TS QUEUE(WS-QNAME) FROM(WS-KEY)
                    ITEM(WS-ITEM) REWRITE RESP(WS-RESP) END-EXEC
           END-IF
           PERFORM 3100-LIST-PAGE.

       3300-LIST-PREV.
           IF WS-DETAIL
               MOVE 'PAGING APPLIES TO THE HELD-ORDER LIST' TO OC-MSG
               PERFORM 4900-REFRESH
               EXIT PARAGRAPH
           END-IF
           IF OC-PAGE <= 1
               MOVE 'ALREADY AT THE FIRST PAGE' TO OC-MSG
               PERFORM 3100-LIST-PAGE
               EXIT PARAGRAPH
           END-IF
           SUBTRACT 1 FROM OC-PAGE
           PERFORM 3100-LIST-PAGE.

      *----------------------------------------------------------------*
      * ORDER + ITS WARNINGS                                           *
      *----------------------------------------------------------------*
       4000-READ-WARNINGS.
           MOVE 'D' TO WS-MODE
           MOVE 'N' TO WS-FOUND
           MOVE 0 TO WS-W-N WS-W-OPEN
           MOVE SPACES TO WS-O-STATUS WS-O-ACCOUNT WS-O-SOLICITED
                          WS-O-SUIT
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               SELECT STATUS, ACCOUNT_NO, COALESCE(SOLICITED, 'U'),
                      COALESCE(SUIT_RESULT, 'PA')
                 INTO :WS-O-STATUS, :WS-O-ACCOUNT, :WS-O-SOLICITED,
                      :WS-O-SUIT
                 FROM WCL_ORD.ORD_ORDER
                WHERE ORDER_ID = :OC-ORDER-ID
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               STRING 'ORDER ' OC-ORDER-ID ' NOT FOUND'
                      DELIMITED BY SIZE INTO OC-MSG
               EXEC SQL ROLLBACK END-EXEC
               EXIT PARAGRAPH
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO OC-MSG
               EXIT PARAGRAPH
           END-EVALUATE
           MOVE 'Y' TO WS-FOUND
           PERFORM 8300-DECLARE-WARN
           EXEC SQL OPEN CWARN END-EXEC
           MOVE 'N' TO WS-W-EOF
           PERFORM UNTIL WS-W-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-WARN
           END-PERFORM
           EXEC SQL CLOSE CWARN END-EXEC
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
           END-IF.

       4900-REFRESH.
           IF WS-DETAIL
               PERFORM 4000-READ-WARNINGS
           ELSE
               PERFORM 3100-LIST-PAGE
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO ORDM06AO
           MOVE WS-USERID TO USERIDO
           IF WS-LIST
               MOVE 'L' TO OC-STATE
               PERFORM 5100-SHOW-LIST
           ELSE
               MOVE 'D' TO OC-STATE
               PERFORM 5200-SHOW-DETAIL
           END-IF
           MOVE OC-MSG TO MSGO
           MOVE WS-MSG2 TO MSG2O
           MOVE SPACES TO OC-MSG WS-MSG2
           EXEC CICS SEND MAP('ORDM06A') MAPSET('ORDM0600') ERASE
           END-EXEC.

       5100-SHOW-LIST.
           MOVE 'HELD-ORDER LIST' TO MODEO
           MOVE 'S ORDER ID         ACCOUNT    SD SECURITY     '
             TO HDRO
           MOVE '   QUANTITY  SOL ENTERED  WA' TO HDRO(47:28)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L-N
               MOVE LT-ORDER-ID(WS-I)   TO LN-ORDER-ID
               MOVE LT-ACCOUNT(WS-I)    TO LN-ACCOUNT
               MOVE LT-SIDE(WS-I)       TO LN-SIDE
               MOVE LT-SECURITY(WS-I)   TO LN-SECURITY
               MOVE LT-QTY(WS-I)        TO LN-QTY
               MOVE LT-SOLICITED(WS-I)  TO LN-SOLICITED
               MOVE LT-ENTERED-BY(WS-I) TO LN-ENTERED-BY
               MOVE LT-WARN(WS-I)       TO LN-WARN
               MOVE WS-L-ID(WS-I)       TO LN-ORDER-ID
               PERFORM 5300-PUT-LINE
           END-PERFORM
           COMPUTE WS-NXT = WS-L-N + 1
           PERFORM VARYING WS-I FROM WS-NXT BY 1 UNTIL WS-I > 8
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           MOVE OC-PAGE TO WS-PAGE-ED
           MOVE SPACES TO WS-PAGE-TXT
           IF WS-SCOPE = 'A'
               STRING 'PAGE ' WS-PAGE-ED '  ACCOUNT ' WS-SCOPE-VALUE
                      DELIMITED BY SIZE INTO WS-PAGE-TXT
           ELSE
               STRING 'PAGE ' WS-PAGE-ED '  ENTERED BY ' WS-SCOPE-VALUE
                      DELIMITED BY SIZE INTO WS-PAGE-TXT
           END-IF
           IF WS-L-MORE = 'Y'
               MOVE '  MORE' TO WS-PAGE-TXT(35:6)
           END-IF
           MOVE WS-PAGE-TXT TO PAGEO
           MOVE DFHBMPRO TO ACKTYPEA ACKTEXTA
           MOVE 'S=WARNINGS  ENTER=ORDER ID  PF7/PF8=PAGE  PF3=RETURN'
                TO KEYSO.

       5200-SHOW-DETAIL.
           MOVE OC-ORDER-ID TO ORDIDO
           IF WS-FOUND = 'Y'
               MOVE WS-O-ACCOUNT TO ACCTO
               MOVE WS-O-STATUS TO STATO
               MOVE WS-O-SUIT TO SUITO
               EVALUATE WS-O-SUIT
                 WHEN 'WH'
                   IF WS-O-SOLICITED = 'S'
                       MOVE 'HELD - ADVISOR RATIONALE (R)' TO MODEO
                   ELSE
                       MOVE 'HELD - CLIENT ACKNOWLEDGEMENT (C)'
                            TO MODEO
                   END-IF
                 WHEN 'WA'
                   MOVE 'WARNED AND ACKNOWLEDGED' TO MODEO
                 WHEN OTHER
                   MOVE 'NO SUITABILITY WARNINGS' TO MODEO
               END-EVALUATE
           END-IF
           MOVE 'A RULE       RS         VALUE THRESHOLD' TO HDRO
           MOVE '                          ACK' TO HDRO(49:27)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-W-N
               MOVE WT-RULE(WS-I)      TO WL-RULE
               MOVE WT-RESULT(WS-I)    TO WL-RESULT
               MOVE SPACES TO WL-VALUE
               IF WT-VALUE-NULL(WS-I) >= 0 AND WT-VALUE(WS-I) >= 0
                   MOVE WT-VALUE(WS-I) TO WS-VAL-ED
                   MOVE WS-VAL-ED TO WL-VALUE
               END-IF
               MOVE WT-THRESHOLD(WS-I) TO WL-THRESHOLD
               IF WT-ACKED(WS-I) = 'Y'
                   MOVE SPACES TO WL-ACK
                   STRING WT-ACK-TYPE(WS-I) ' ' WT-ACK-BY(WS-I)
                          DELIMITED BY SIZE INTO WL-ACK
               ELSE
                   MOVE 'OPEN' TO WL-ACK
               END-IF
               PERFORM 5300-PUT-LINE
               IF WT-ACKED(WS-I) = 'Y'
                   PERFORM 5400-PROTECT-SEL
               END-IF
           END-PERFORM
           COMPUTE WS-NXT = WS-W-N + 1
           PERFORM VARYING WS-I FROM WS-NXT BY 1 UNTIL WS-I > 8
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           IF WS-O-SUIT = 'WH' AND WS-W-OPEN > 0
              AND WS-O-STATUS = 'NW'
               IF WS-O-SOLICITED = 'S'
                   MOVE 'R' TO ACKTYPEO
               ELSE
                   MOVE 'C' TO ACKTYPEO
               END-IF
               MOVE 'A=ACK WARNING  PF5=ACK ALL  PF4=LIST  PF2=DETAIL  P
      -             'F3=RETURN' TO KEYSO
           ELSE
               MOVE DFHBMPRO TO ACKTYPEA ACKTEXTA
               MOVE 'PF4=HELD-ORDER LIST  PF2=ORDER DETAIL  PF3=RETURN'
                    TO KEYSO
               IF WS-FOUND = 'Y' AND OC-MSG = SPACES
                   IF WS-W-N = 0
                       MOVE 'ORDER HAS NO SUITABILITY WARNINGS'
                            TO OC-MSG
                   ELSE
                       MOVE 'NOTHING LEFT TO ACKNOWLEDGE ON THIS ORDER'
                            TO OC-MSG
                   END-IF
               END-IF
           END-IF.

       5300-PUT-LINE.
           IF WS-LIST
               EVALUATE WS-I
                 WHEN 1 MOVE WS-LINE TO LIN01O
                 WHEN 2 MOVE WS-LINE TO LIN02O
                 WHEN 3 MOVE WS-LINE TO LIN03O
                 WHEN 4 MOVE WS-LINE TO LIN04O
                 WHEN 5 MOVE WS-LINE TO LIN05O
                 WHEN 6 MOVE WS-LINE TO LIN06O
                 WHEN 7 MOVE WS-LINE TO LIN07O
                 WHEN 8 MOVE WS-LINE TO LIN08O
               END-EVALUATE
           ELSE
               EVALUATE WS-I
                 WHEN 1 MOVE WS-WLINE TO LIN01O
                 WHEN 2 MOVE WS-WLINE TO LIN02O
                 WHEN 3 MOVE WS-WLINE TO LIN03O
                 WHEN 4 MOVE WS-WLINE TO LIN04O
                 WHEN 5 MOVE WS-WLINE TO LIN05O
                 WHEN 6 MOVE WS-WLINE TO LIN06O
                 WHEN 7 MOVE WS-WLINE TO LIN07O
                 WHEN 8 MOVE WS-WLINE TO LIN08O
               END-EVALUATE
           END-IF.

       5400-PROTECT-SEL.
           EVALUATE WS-I
             WHEN 1 MOVE DFHBMPRO TO SEL01A
             WHEN 2 MOVE DFHBMPRO TO SEL02A
             WHEN 3 MOVE DFHBMPRO TO SEL03A
             WHEN 4 MOVE DFHBMPRO TO SEL04A
             WHEN 5 MOVE DFHBMPRO TO SEL05A
             WHEN 6 MOVE DFHBMPRO TO SEL06A
             WHEN 7 MOVE DFHBMPRO TO SEL07A
             WHEN 8 MOVE DFHBMPRO TO SEL08A
           END-EVALUATE.

      *----------------------------------------------------------------*
      * ACKNOWLEDGE (ORDSP007)                                         *
      *----------------------------------------------------------------*
       6000-ACK-ALL.
           PERFORM 4000-READ-WARNINGS
           IF WS-FOUND NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE 'ALL' TO A-RULE
           PERFORM 6200-CALL-ACK.

       6100-ACK-SELECTED.
           PERFORM 4000-READ-WARNINGS
           IF WS-FOUND NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO WS-SEL-CNT
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               MOVE SPACES TO WS-SEL
               EVALUATE WS-I
                 WHEN 1 IF SEL01L > 0 MOVE SEL01I TO WS-SEL END-IF
                 WHEN 2 IF SEL02L > 0 MOVE SEL02I TO WS-SEL END-IF
                 WHEN 3 IF SEL03L > 0 MOVE SEL03I TO WS-SEL END-IF
                 WHEN 4 IF SEL04L > 0 MOVE SEL04I TO WS-SEL END-IF
                 WHEN 5 IF SEL05L > 0 MOVE SEL05I TO WS-SEL END-IF
                 WHEN 6 IF SEL06L > 0 MOVE SEL06I TO WS-SEL END-IF
                 WHEN 7 IF SEL07L > 0 MOVE SEL07I TO WS-SEL END-IF
                 WHEN 8 IF SEL08L > 0 MOVE SEL08I TO WS-SEL END-IF
               END-EVALUATE
               IF WS-SEL NOT = SPACES
                   MOVE FUNCTION UPPER-CASE(WS-SEL) TO WS-SEL
                   IF WS-SEL NOT = 'A'
                       MOVE 'ONLY A (ACKNOWLEDGE) IS VALID' TO OC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   IF WS-I > WS-W-N
                       MOVE 'NO WARNING ON THAT LINE' TO OC-MSG
                       EXIT PARAGRAPH
                   END-IF
                   ADD 1 TO WS-SEL-CNT
                   MOVE WS-I TO WS-SEL-N
               END-IF
           END-PERFORM
           IF OC-MSG NOT = SPACES
               EXIT PARAGRAPH
           END-IF
           EVALUATE WS-SEL-CNT
             WHEN 0
               MOVE 'TYPE A ON A WARNING TO ACKNOWLEDGE IT, OR PF5
      -             ' FOR ALL' TO OC-MSG
             WHEN 1
               IF WT-ACKED(WS-SEL-N) = 'Y'
                   STRING WT-RULE(WS-SEL-N)
                          ' IS ALREADY ACKNOWLEDGED'
                          DELIMITED BY SIZE INTO OC-MSG
               ELSE
                   MOVE WS-W-RULE(WS-SEL-N) TO A-RULE
                   PERFORM 6200-CALL-ACK
               END-IF
             WHEN OTHER
               MOVE 'ACKNOWLEDGE ONE WARNING AT A TIME (PF5 = ALL)'
                    TO OC-MSG
           END-EVALUATE.

       6200-CALL-ACK.
           MOVE SPACES TO WS-ACK-TYPE WS-ACK-TEXT
           IF ACKTYPEL > 0
               MOVE FUNCTION UPPER-CASE(ACKTYPEI) TO WS-ACK-TYPE
           ELSE
               IF WS-O-SOLICITED = 'S'
                   MOVE 'R' TO WS-ACK-TYPE
               ELSE
                   MOVE 'C' TO WS-ACK-TYPE
               END-IF
           END-IF
           IF ACKTEXTL > 0
               MOVE ACKTEXTI TO WS-ACK-TEXT
           END-IF
           PERFORM 7000-REQUEST-ID
           MOVE SPACES TO A-SUIT SP-RESULT-CODE SP-RESULT-MSG
           MOVE 0 TO A-REMAINING
           CALL 'ORDSP007' USING A-REQUEST-ID OC-ORDER-ID A-RULE
                WS-ACK-TYPE WS-USERID WS-ACK-TEXT A-REMAINING A-SUIT
                SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           IF SP-RESULT-CODE = '0000'
               MOVE SP-RESULT-MSG TO OC-MSG
               MOVE SP-RESULT-MSG(80:79) TO WS-MSG2
           ELSE
               STRING 'REJECTED ' SP-RESULT-CODE ': ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
               MOVE SP-RESULT-MSG(65:79) TO WS-MSG2
           END-IF
           PERFORM 4000-READ-WARNINGS.

       7000-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO A-REQUEST-ID
      *>       TIME FIRST: ORDSP007 DERIVES ITS EVENT ID FROM THE
      *>       REQUEST ID, AND TASK NUMBERS RESTART WITH EACH REGION
           STRING WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO A-REQUEST-ID.

      *----------------------------------------------------------------*
      * SQL (READ ONLY)                                                *
      *----------------------------------------------------------------*
       8000-CONNECT.
           MOVE 'Y' TO WS-SQL-OK
           IF WS-CONNECTED = 'Y'
               EXIT PARAGRAPH
           END-IF
           DISPLAY 'DATASRC' UPON ENVIRONMENT-NAME
           ACCEPT WS-DATASRC FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_USR' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBUSR FROM ENVIRONMENT-VALUE
           DISPLAY 'DATASRC_PWD' UPON ENVIRONMENT-NAME
           ACCEPT WS-DBPWD FROM ENVIRONMENT-VALUE
           EXEC SQL
               CONNECT TO :WS-DATASRC USER :WS-DBUSR USING :WS-DBPWD
           END-EXEC
           IF SQLCODE = 0
               MOVE 'Y' TO WS-CONNECTED
           ELSE
               PERFORM 8900-SQL-ERROR
           END-IF.

       8100-DECLARE-LIST.
      *>    CLEAR THE CURSOR-INIT FLAG ON THE FIRST CALL IN THE REGION
      *>    ONLY; A SECOND DECLARE FAILS WITH SQLCODE -110
           IF WS-X-HELD-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-ORDO0600-CHELD
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-ORDO0600-CHELD
           END-IF
           EXEC SQL
               DECLARE CHELD CURSOR FOR
               SELECT O.ORDER_ID, O.ACCOUNT_NO, O.SIDE, O.SECURITY_ID,
                      O.QTY, COALESCE(O.SOLICITED, 'U'),
                      COALESCE(O.ENTERED_BY, ' '),
                      (SELECT COUNT(*)
                         FROM WCL_ORD.ORD_CHECK_RESULT C
                        WHERE C.ORDER_ID = O.ORDER_ID
                          AND C.RESULT = 'WA'
                          AND C.ACK_TS IS NULL)
                 FROM WCL_ORD.ORD_ORDER O
                WHERE TRIM(O.STATUS) = 'NW'
                  AND O.SUIT_RESULT = 'WH'
                  AND ((:WS-SCOPE = 'A'
                        AND TRIM(O.ACCOUNT_NO) = TRIM(:WS-SCOPE-VALUE))
                    OR (:WS-SCOPE = 'U'
                        AND TRIM(O.ENTERED_BY) = TRIM(:WS-SCOPE-VALUE)))
                  AND (TRIM(:WS-AFTER) = ''
                       OR O.ORDER_ID < :WS-AFTER)
                ORDER BY O.ORDER_ID DESC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-X-HELD-DECL
           END-IF.

       8200-FETCH-LIST.
           ADD 1 TO WS-I GIVING WS-L-FETCHED
           EXEC SQL
               FETCH CHELD INTO :WS-F-ORDER-ID, :WS-F-ACCOUNT,
                    :WS-F-SIDE, :WS-F-SECURITY, :WS-F-QTY,
                    :WS-F-SOLICITED, :WS-F-ENTERED-BY, :WS-F-WARN
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-L-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-L-EOF
             WHEN WS-L-N >= 8
               MOVE 'Y' TO WS-L-MORE WS-L-EOF
             WHEN OTHER
               ADD 1 TO WS-L-N
               MOVE WS-F-ORDER-ID TO LT-ORDER-ID(WS-L-N)
               MOVE WS-F-ACCOUNT TO LT-ACCOUNT(WS-L-N)
               MOVE WS-F-SIDE TO LT-SIDE(WS-L-N)
               MOVE WS-F-SECURITY TO LT-SECURITY(WS-L-N)
               MOVE WS-F-QTY TO LT-QTY(WS-L-N)
               MOVE WS-F-SOLICITED TO LT-SOLICITED(WS-L-N)
               MOVE WS-F-ENTERED-BY TO LT-ENTERED-BY(WS-L-N)
               MOVE WS-F-WARN TO LT-WARN(WS-L-N)
               MOVE WS-F-ORDER-ID TO WS-L-ID(WS-L-N)
           END-EVALUATE.

       8300-DECLARE-WARN.
           IF WS-X-WARN-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-ORDO0600-CWARN
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-ORDO0600-CWARN
           END-IF
           EXEC SQL
               DECLARE CWARN CURSOR FOR
               SELECT RULE_ID, RESULT, COALESCE(VALUE, -1),
                      COALESCE(THRESHOLD, ' '),
                      COALESCE(ACK_TYPE, ' '), COALESCE(ACK_BY, ' '),
                      COALESCE(CAST(ACK_TS AS CHAR(26)), ' ')
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :OC-ORDER-ID
                  AND RESULT = 'WA'
                ORDER BY RULE_ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-X-WARN-DECL
           END-IF.

       8400-FETCH-WARN.
           EXEC SQL
               FETCH CWARN INTO :WS-G-RULE, :WS-G-RESULT,
                    :WS-G-VALUE, :WS-G-THRESHOLD,
                    :WS-G-ACK-TYPE, :WS-G-ACK-BY, :WS-G-ACK-TS
           END-EXEC
           EVALUATE TRUE
             WHEN SQLCODE = 100
               MOVE 'Y' TO WS-W-EOF
             WHEN SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE 'Y' TO WS-W-EOF
             WHEN WS-W-N >= 8
               MOVE 'Y' TO WS-W-EOF
             WHEN OTHER
               ADD 1 TO WS-W-N
               MOVE WS-G-RULE       TO WT-RULE(WS-W-N)
               MOVE WS-G-RESULT     TO WT-RESULT(WS-W-N)
               MOVE WS-G-VALUE      TO WT-VALUE(WS-W-N)
               MOVE WS-G-VALUE-NULL TO WT-VALUE-NULL(WS-W-N)
               MOVE WS-G-THRESHOLD  TO WT-THRESHOLD(WS-W-N)
               MOVE WS-G-ACK-TYPE   TO WT-ACK-TYPE(WS-W-N)
               MOVE WS-G-ACK-BY     TO WT-ACK-BY(WS-W-N)
               IF WS-G-ACK-TS = SPACES
                   MOVE 'N' TO WT-ACKED(WS-W-N)
               ELSE
                   MOVE 'Y' TO WT-ACKED(WS-W-N)
               END-IF
               MOVE WS-G-RULE TO WS-W-RULE(WS-W-N)
               IF WT-ACKED(WS-W-N) = 'N'
                   ADD 1 TO WS-W-OPEN
               END-IF
           END-EVALUATE.

       8900-SQL-ERROR.
           MOVE 'N' TO WS-SQL-OK
           MOVE SQLCODE TO WS-E-SQLCODE
           MOVE SPACES TO WS-DB-ERR
           STRING 'DATABASE ERROR SQLCODE ' WS-E-SQLCODE
                  DELIMITED BY SIZE INTO WS-DB-ERR
           EXEC SQL ROLLBACK END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           EXIT.
