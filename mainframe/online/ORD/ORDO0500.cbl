      *================================================================*
      * ORDO0500 - SUPERVISOR REVIEW QUEUE OE04 (MAP ORDM05A)          *
      * REACHED FROM MENU OPTION 5 (TRANSACTION OE04: SUPERVISORS).    *
      * LIST   ORDERS WITH AN ORD-BR-036 EXCESSIVE-TRADING WARNING     *
      *        (ORD-BR-036: WA AND SUPERVISOR REVIEW QUEUE), NEWEST    *
      *        FIRST, 8 PER PAGE, ALL ACCOUNTS OR THE CONTEXT ACCOUNT. *
      *        REVIEW = PENDING UNTIL A SUPERVISOR RECORDS IT IN       *
      *        ORD_OVERRIDE (ORDER_ID, RULE ORD-BR-036).               *
      *        S ON A ROW -> THE ORDER'S REVIEW. ENTER WITH AN ORDER   *
      *        ID -> THAT ORDER. PF7 / PF8 PAGE (KEYSET ON ORDER ID,   *
      *        PAGE KEYS IN TS QUEUE OE04 + TERMINAL).                 *
      * DETAIL THE ORDER'S SUITABILITY HITS (ORD_CHECK_RESULT) AND THE *
      *        RECORDED REVIEW. PF5 RECORDS THE REVIEW: CODE RVOK      *
      *        (REVIEWED OK) OR RVES (ESCALATED TO COMPLIANCE) AND A   *
      *        REASON TEXT; ORD-BR-038 / SOD-03: NOT THE ENTERING USER.*
      *        PF6 -> SUITABILITY WARNINGS (OE06).                     *
      *        PF4 / ENTER WITH A BLANK ORDER ID -> BACK TO THE LIST.  *
      * PF2 ORDER DETAIL (OE02), PF3 RETURN TO OC-RETURN-PGM.          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       PROGRAM-ID. ORDO0500.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> EXTERNAL: SURVIVES IS INITIAL BETWEEN TASKS OF THE REGION
       01  WS-X5-REV-DECL EXTERNAL      PIC X(1).
       01  WS-X5-HIT-DECL EXTERNAL      PIC X(1).
       COPY ORDCOMM.
       COPY ORDM0500.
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
      *> REVIEW QUEUE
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
               10  LT-REVIEW            PIC X(8).
       01  WS-SCOPE                     PIC X(1).
       01  WS-SCOPE-VALUE               PIC X(10).
       01  WS-AFTER                     PIC X(16).
       01  WS-QNAME                     PIC X(8).
       01  WS-KEY                       PIC X(16).
       01  WS-ITEM                      PIC S9(4) COMP.
       01  WS-PAGE-ED                   PIC Z9.
      *> ORDER + HITS + REVIEW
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
       01  WS-O-ENTERED-BY              PIC X(8).
       01  WS-O-REVIEW                  PIC X(1) VALUE 'N'.
       01  WS-O-036                     PIC X(1) VALUE 'N'.
       01  WS-RV-APPROVER               PIC X(8).
       01  WS-RV-REASON                 PIC X(120).
       01  WS-RV-CODE                   PIC X(4).
       01  WS-RV-TEXT                   PIC X(60).
       01  WS-RV-STORE                  PIC X(120).
       01  WS-IN-ORDER                  PIC X(16).
       01  WS-LINE.
           05  LN-ORDER-ID              PIC X(16).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-ACCOUNT               PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-SIDE                  PIC X(2).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-SECURITY              PIC X(10).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-QTY                   PIC Z(5)9.9999.
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-SOLICITED             PIC X(1).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-ENTERED-BY            PIC X(8).
           05  FILLER                   PIC X(1) VALUE SPACE.
           05  LN-REVIEW                PIC X(8).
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
       01  WS-F-REVIEW                  PIC X(8).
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
       01  WS-N-OVR                     PIC S9(9).
       01  WS-N-036                     PIC S9(9).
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
           STRING 'OE04' EIBTRMID DELIMITED BY SIZE INTO WS-QNAME
           IF EIBCALEN = 0
      *>       TYPED DIRECTLY: START AT THE REVIEW QUEUE
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               MOVE 'ORDO0000' TO OC-RETURN-PGM
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
               IF NOT OC-VALID
                   EXEC CICS ABEND ABCODE('OCA1') END-EXEC
               END-IF
           END-IF
           IF OC-RETURN-PGM = SPACES OR OC-RETURN-PGM = 'ORDO0500'
               MOVE 'ORDO0000' TO OC-RETURN-PGM
           END-IF
           IF OC-FROM-PGM NOT = 'ORDO0500'
               PERFORM 1100-FIRST-ENTRY
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ORDO0500' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE04')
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
               PERFORM 4000-READ-ORDER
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
               MOVE 'ORDO0500' TO OC-FROM-PGM
               EXEC CICS XCTL PROGRAM(OC-RETURN-PGM)
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-ENTER
             WHEN DFHPF5
               EXEC CICS RECEIVE MAP('ORDM05A') MAPSET('ORDM0500')
                    RESP(WS-RESP) END-EXEC
               IF WS-DETAIL
                   PERFORM 6000-RECORD-REVIEW
               ELSE
                   MOVE 'PF5 RECORDS THE REVIEW OF ONE ORDER'
                        TO OC-MSG
               END-IF
               PERFORM 4900-REFRESH
               PERFORM 5000-SEND
             WHEN DFHPF4
               IF WS-DETAIL
                   MOVE SPACES TO OC-ORDER-ID
                   PERFORM 3000-LIST-FIRST
               ELSE
                   MOVE 'ALREADY ON THE REVIEW QUEUE' TO OC-MSG
               END-IF
               PERFORM 5000-SEND
             WHEN DFHPF2
               IF OC-ORDER-ID = SPACES
                   MOVE 'PF2 NEEDS AN ORDER - SELECT ONE FIRST'
                        TO OC-MSG
                   PERFORM 4900-REFRESH
                   PERFORM 5000-SEND
               ELSE
                   MOVE 'ORDO0500' TO OC-FROM-PGM OC-RETURN-PGM
                   MOVE SPACES TO OC-STATE
                   EXEC CICS XCTL PROGRAM('ORDO0200')
                        COMMAREA(ORD-COMMAREA)
                        LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
               END-IF
             WHEN DFHPF6
               IF OC-ORDER-ID = SPACES
                   MOVE 'PF6 NEEDS AN ORDER - SELECT ONE FIRST'
                        TO OC-MSG
                   PERFORM 4900-REFRESH
                   PERFORM 5000-SEND
               ELSE
                   MOVE 'ORDO0500' TO OC-FROM-PGM OC-RETURN-PGM
                   MOVE SPACES TO OC-STATE
                   EXEC CICS XCTL PROGRAM('ORDO0600')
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
               MOVE 'INVALID KEY - ENTER PF2 PF3 PF4 PF5 PF6 PF7 PF8'
                    TO OC-MSG
               PERFORM 4900-REFRESH
               PERFORM 5000-SEND
           END-EVALUATE.

       2100-ENTER.
           MOVE SPACES TO WS-IN-ORDER
           EXEC CICS RECEIVE MAP('ORDM05A') MAPSET('ORDM0500')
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
                       PERFORM 4000-READ-ORDER
                   END-IF
               ELSE
                   PERFORM 4000-READ-ORDER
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
               PERFORM 4000-READ-ORDER
             WHEN WS-IN-ORDER NOT = SPACES
               MOVE WS-IN-ORDER TO OC-ORDER-ID
               MOVE 'D' TO WS-MODE
               PERFORM 4000-READ-ORDER
             WHEN OTHER
               CONTINUE
           END-EVALUATE.

      *----------------------------------------------------------------*
      * REVIEW QUEUE (KEYSET PAGES OF 8)                            *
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
               MOVE 'NO ORDERS AWAIT SUPERVISOR REVIEW' TO OC-MSG
           END-IF.

       3100-LIST-PAGE.
           MOVE 'L' TO WS-MODE
           IF OC-ACCOUNT NOT = SPACES
               MOVE 'A' TO WS-SCOPE
               MOVE OC-ACCOUNT TO WS-SCOPE-VALUE
           ELSE
               MOVE '*' TO WS-SCOPE
               MOVE SPACES TO WS-SCOPE-VALUE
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
               EXEC SQL OPEN CREV END-EXEC
               PERFORM UNTIL WS-L-EOF = 'Y' OR WS-SQL-OK = 'N'
                   PERFORM 8200-FETCH-LIST
               END-PERFORM
               EXEC SQL CLOSE CREV END-EXEC
               EXEC SQL ROLLBACK END-EXEC
           END-IF
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
           END-IF.

       3200-LIST-NEXT.
           IF WS-DETAIL
               MOVE 'PAGING APPLIES TO THE REVIEW QUEUE' TO OC-MSG
               PERFORM 4900-REFRESH
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-LIST-PAGE
           IF WS-L-MORE = 'N'
               MOVE 'NO MORE ORDERS IN THE QUEUE' TO OC-MSG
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
               MOVE 'PAGING APPLIES TO THE REVIEW QUEUE' TO OC-MSG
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
      * ORDER + ITS HITS + REVIEW                                      *
      *----------------------------------------------------------------*
       4000-READ-ORDER.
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
           MOVE SPACES TO WS-O-ENTERED-BY
           MOVE 'N' TO WS-O-REVIEW WS-O-036
           EXEC SQL
               SELECT O.STATUS, O.ACCOUNT_NO,
                      COALESCE(O.SOLICITED, 'U'),
                      COALESCE(O.SUIT_RESULT, 'PA'),
                      COALESCE(O.ENTERED_BY, ' ')
                 INTO :WS-O-STATUS, :WS-O-ACCOUNT, :WS-O-SOLICITED,
                      :WS-O-SUIT, :WS-O-ENTERED-BY
                 FROM WCL_ORD.ORD_ORDER O
                WHERE O.ORDER_ID = :OC-ORDER-ID
           END-EXEC
           CONTINUE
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
           MOVE 0 TO WS-N-036 WS-N-OVR
           EXEC SQL
               SELECT COUNT(*) INTO :WS-N-036
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :OC-ORDER-ID
                  AND TRIM(RULE_ID) = 'ORD-BR-036'
           END-EXEC
           EXEC SQL
               SELECT COUNT(*) INTO :WS-N-OVR
                 FROM WCL_ORD.ORD_OVERRIDE
                WHERE ORDER_ID = :OC-ORDER-ID
                  AND TRIM(RULE_ID) = 'ORD-BR-036'
           END-EXEC
           CONTINUE
           IF WS-N-036 > 0
               MOVE 'Y' TO WS-O-036
           END-IF
           IF WS-N-OVR > 0
               MOVE 'Y' TO WS-O-REVIEW
           END-IF
           PERFORM 8300-DECLARE-WARN
           EXEC SQL OPEN CWARN END-EXEC
           MOVE 'N' TO WS-W-EOF
           PERFORM UNTIL WS-W-EOF = 'Y' OR WS-SQL-OK = 'N'
               PERFORM 8400-FETCH-WARN
           END-PERFORM
           EXEC SQL CLOSE CWARN END-EXEC
           MOVE SPACES TO WS-RV-APPROVER WS-RV-REASON
           IF WS-O-REVIEW = 'Y' AND WS-SQL-OK = 'Y'
               EXEC SQL
                   SELECT COALESCE(APPROVER, ' '),
                          COALESCE(REASON, ' ')
                     INTO :WS-RV-APPROVER, :WS-RV-REASON
                     FROM WCL_ORD.ORD_OVERRIDE
                    WHERE ORDER_ID = :OC-ORDER-ID
                      AND TRIM(RULE_ID) = 'ORD-BR-036'
               END-EXEC
               CONTINUE
               IF SQLCODE NOT = 0 AND SQLCODE NOT = 100
                   PERFORM 8900-SQL-ERROR
               END-IF
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
           END-IF.

       4900-REFRESH.
           IF WS-DETAIL
               PERFORM 4000-READ-ORDER
           ELSE
               PERFORM 3100-LIST-PAGE
           END-IF.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       5000-SEND.
           MOVE LOW-VALUES TO ORDM05AO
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
           EXEC CICS SEND MAP('ORDM05A') MAPSET('ORDM0500') ERASE
           END-EXEC.

       5100-SHOW-LIST.
           MOVE 'REVIEW QUEUE' TO MODEO
           MOVE 'S ORDER ID         ACCOUNT    SD SECURITY   '
             TO HDRO
           MOVE ' QUANTITY S ENTERED  REVIEW' TO HDRO(44:27)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L-N
               MOVE LT-ACCOUNT(WS-I)    TO LN-ACCOUNT
               MOVE LT-SIDE(WS-I)       TO LN-SIDE
               MOVE LT-SECURITY(WS-I)   TO LN-SECURITY
               MOVE LT-QTY(WS-I)        TO LN-QTY
               MOVE LT-SOLICITED(WS-I)  TO LN-SOLICITED
               MOVE LT-ENTERED-BY(WS-I) TO LN-ENTERED-BY
               MOVE LT-REVIEW(WS-I)     TO LN-REVIEW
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
               STRING 'PAGE ' WS-PAGE-ED '  ALL ACCOUNTS'
                      DELIMITED BY SIZE INTO WS-PAGE-TXT
           END-IF
           IF WS-L-MORE = 'Y'
               MOVE '  MORE' TO WS-PAGE-TXT(35:6)
           END-IF
           MOVE WS-PAGE-TXT TO PAGEO
           MOVE DFHBMPRO TO RSNCODEA REASONA
           MOVE 'S=REVIEW  ENTER=ORDER ID  PF7/PF8=PAGE  PF3=RETURN'
                TO KEYSO.

       5200-SHOW-DETAIL.
           MOVE OC-ORDER-ID TO ORDIDO
           IF WS-FOUND = 'Y'
               MOVE WS-O-ACCOUNT TO ACCTO
               MOVE WS-O-STATUS TO STATO
               MOVE WS-O-SUIT TO SUITO
               EVALUATE TRUE
                 WHEN WS-O-036 = 'N'
                   MOVE 'NOT IN THE SUPERVISOR REVIEW QUEUE' TO MODEO
                 WHEN WS-O-REVIEW = 'Y'
                   MOVE SPACES TO MODEO
                   STRING 'REVIEWED BY ' WS-RV-APPROVER
                          DELIMITED BY SIZE INTO MODEO
                 WHEN OTHER
                   MOVE 'PENDING SUPERVISOR REVIEW BR-036'
                        TO MODEO
               END-EVALUATE
           END-IF
           MOVE '  RULE       RS         VALUE THRESHOLD' TO HDRO
           MOVE '                          ACK' TO HDRO(49:27)
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               PERFORM 5400-PROTECT-SEL
           END-PERFORM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-W-N
               MOVE WT-RULE(WS-I)      TO WL-RULE
               MOVE WT-RESULT(WS-I)    TO WL-RESULT
               MOVE SPACES TO WL-VALUE
               IF WT-VALUE(WS-I) >= 0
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
           END-PERFORM
           MOVE SPACES TO WS-MSG2
           IF WS-FOUND = 'Y' AND WS-O-REVIEW = 'Y'
               STRING 'REVIEW: ' WS-RV-REASON
                      DELIMITED BY SIZE INTO WS-MSG2
           END-IF
           IF WS-FOUND = 'Y' AND WS-O-036 = 'Y'
              AND WS-O-REVIEW = 'N'
               MOVE 'PF5=RECORD REVIEW PF4=QUEUE PF6=WARNINGS PF2=DETAIL
      -             ' PF3=RETURN' TO KEYSO
           ELSE
               MOVE DFHBMPRO TO RSNCODEA REASONA
               MOVE 'PF4=REVIEW QUEUE PF6=WARNINGS PF2=ORDER DETAIL PF3=
      -             'RETURN' TO KEYSO
               IF WS-FOUND = 'Y' AND OC-MSG = SPACES
                  AND WS-O-036 = 'N'
                   MOVE 'ORDER HAS NO ORD-BR-036 REVIEW ITEM' TO OC-MSG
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
      * RECORD THE SUPERVISOR REVIEW (ORD_OVERRIDE)                    *
      *----------------------------------------------------------------*
       6000-RECORD-REVIEW.
           PERFORM 4000-READ-ORDER
           IF WS-FOUND NOT = 'Y'
               EXIT PARAGRAPH
           END-IF
           MOVE SPACES TO WS-RV-CODE WS-RV-TEXT
           IF RSNCODEL > 0
               MOVE FUNCTION UPPER-CASE(RSNCODEI) TO WS-RV-CODE
           END-IF
           IF REASONL > 0
               MOVE REASONI TO WS-RV-TEXT
           END-IF
           EVALUATE TRUE
             WHEN WS-O-036 = 'N'
               MOVE 'ORDER HAS NO ORD-BR-036 REVIEW ITEM' TO OC-MSG
             WHEN WS-O-REVIEW = 'Y'
               STRING 'ORDER ' OC-ORDER-ID ' ALREADY REVIEWED BY '
                      WS-RV-APPROVER DELIMITED BY SIZE INTO OC-MSG
             WHEN FUNCTION TRIM(WS-USERID) =
                  FUNCTION TRIM(WS-O-ENTERED-BY)
               STRING 'SOD-03 ' WS-USERID ' ENTERED ORDER '
                      OC-ORDER-ID ' - ANOTHER SUPERVISOR MUST REVIEW'
                      DELIMITED BY SIZE INTO OC-MSG
             WHEN WS-RV-CODE NOT = 'RVOK' AND WS-RV-CODE NOT = 'RVES'
               MOVE 'REVIEW CODE MUST BE RVOK OR RVES' TO OC-MSG
             WHEN WS-RV-TEXT = SPACES
               MOVE 'REVIEW NEEDS A REASON TEXT' TO OC-MSG
             WHEN OTHER
               PERFORM 6100-INSERT-REVIEW
           END-EVALUATE.

       6100-INSERT-REVIEW.
           MOVE SPACES TO WS-RV-STORE
           STRING WS-RV-CODE ' ' WS-RV-TEXT
                  DELIMITED BY SIZE INTO WS-RV-STORE
           PERFORM 8000-CONNECT
           IF WS-SQL-OK = 'N'
               MOVE WS-DB-ERR TO OC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL
               INSERT INTO WCL_ORD.ORD_OVERRIDE
                   (ORDER_ID, RULE_ID, APPROVER, REASON)
               VALUES (:OC-ORDER-ID, 'ORD-BR-036', :WS-USERID,
                    :WS-RV-STORE)
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
               MOVE WS-DB-ERR TO OC-MSG
               EXIT PARAGRAPH
           END-IF
           EXEC SQL COMMIT END-EXEC
           MOVE SPACES TO OC-MSG
           STRING 'ORDER ' OC-ORDER-ID ' REVIEW ' WS-RV-CODE
                  ' RECORDED BY ' WS-USERID
                  DELIMITED BY SIZE INTO OC-MSG.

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
           IF WS-X5-REV-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-ORDO0500-CREV
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-ORDO0500-CREV
           END-IF
           EXEC SQL
               DECLARE CREV CURSOR FOR
               SELECT O.ORDER_ID, O.ACCOUNT_NO, O.SIDE, O.SECURITY_ID,
                      O.QTY, COALESCE(O.SOLICITED, 'U'),
                      COALESCE(O.ENTERED_BY, ' '),
                      CASE WHEN (SELECT COUNT(*)
                                   FROM WCL_ORD.ORD_OVERRIDE V
                                  WHERE V.ORDER_ID = O.ORDER_ID
                                    AND TRIM(V.RULE_ID) = 'ORD-BR-036')
                                > 0
                           THEN 'REVIEWED' ELSE 'PENDING' END
                 FROM WCL_ORD.ORD_ORDER O
                WHERE (SELECT COUNT(*)
                         FROM WCL_ORD.ORD_CHECK_RESULT C
                        WHERE C.ORDER_ID = O.ORDER_ID
                          AND TRIM(C.RULE_ID) = 'ORD-BR-036') > 0
                  AND (:WS-SCOPE <> 'A'
                       OR TRIM(O.ACCOUNT_NO) = TRIM(:WS-SCOPE-VALUE))
                  AND (TRIM(:WS-AFTER) = ''
                       OR O.ORDER_ID < :WS-AFTER)
                ORDER BY O.ORDER_ID DESC
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-X5-REV-DECL
           END-IF.

       8200-FETCH-LIST.
           ADD 1 TO WS-I GIVING WS-L-FETCHED
           EXEC SQL
               FETCH CREV INTO :WS-F-ORDER-ID, :WS-F-ACCOUNT,
                    :WS-F-SIDE, :WS-F-SECURITY, :WS-F-QTY,
                    :WS-F-SOLICITED, :WS-F-ENTERED-BY, :WS-F-REVIEW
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
               MOVE WS-F-REVIEW TO LT-REVIEW(WS-L-N)
               MOVE WS-F-ORDER-ID TO WS-L-ID(WS-L-N)
           END-EVALUATE.

       8300-DECLARE-WARN.
           IF WS-X5-HIT-DECL = 'X'
               MOVE 'X' TO GIXSQL-CI-F-ORDO0500-CWARN
           ELSE
               MOVE SPACE TO GIXSQL-CI-F-ORDO0500-CWARN
           END-IF
           EXEC SQL
               DECLARE CWARN CURSOR FOR
               SELECT RULE_ID, RESULT, COALESCE(VALUE, -1),
                      COALESCE(THRESHOLD, ' '),
                      COALESCE(ACK_TYPE, ' '), COALESCE(ACK_BY, ' '),
                      COALESCE(CAST(ACK_TS AS CHAR(26)), ' ')
                 FROM WCL_ORD.ORD_CHECK_RESULT
                WHERE ORDER_ID = :OC-ORDER-ID
                ORDER BY RULE_ID
           END-EXEC
           IF SQLCODE NOT = 0
               PERFORM 8900-SQL-ERROR
           ELSE
               MOVE 'X' TO WS-X5-HIT-DECL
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
