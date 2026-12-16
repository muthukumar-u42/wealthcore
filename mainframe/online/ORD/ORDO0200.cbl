      *================================================================*
      * ORDO0200 - ORDER DETAIL / AMEND / CANCEL (TRANSACTION OE02,    *
      * MAP ORDM02A). ENTERED BY XCTL FROM THE BLOTTER (S ON A ROW) OR *
      * THE MENU (OPTION 3) WITH OC-ORDER-ID; PF3 GOES BACK TO         *
      * OC-RETURN-PGM, WHICH RE-SHOWS ITS OWN CONTEXT (BLOTTER PAGE).  *
      *   ENTER  RE-READ THE ORDER (ORDSP005).                         *
      *   PF5    AMEND: NEW QTY / LIMIT / TIF (BLANK = KEEP) + REASON  *
      *          THROUGH ORDSP002 (RE-VALIDATED WITH THE SUBMIT RULES, *
      *          OPTIMISTIC ON STATUS + UPD_SEQ, SA/RT BACK TO NW).    *
      *   PF11   CANCEL: FIRST PRESS ARMS (OC-STATE 'C'), A SECOND     *
      *          PF11 CALLS ORDSP003; ANY OTHER KEY DISARMS.           *
      * AMEND FIELDS ARE OPEN ONLY WHILE THE ORDER IS NW / SA / RT     *
      * (CTR-BR-003); PF / FL BELONG TO TRD, SR / CX ARE FINAL.        *
      * EVERY UPDATE CARRIES A REQUEST ID UNIQUE TO THE KEY PRESS      *
      * (ORD_SP_REQUEST_LOG IDEMPOTENCY, WC-SP-004).                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDO0200.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ORDCOMM.
       COPY ORDM0200.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-NUM                       PIC S9(13)V9(6) COMP-3.
       01  WS-QTY-ED                    PIC Z(9)9.9999.
       01  WS-LIMIT-ED                  PIC Z(4)9.999999.
       01  WS-MSG2                      PIC X(79) VALUE SPACES.
       01  WS-CURSOR-FLD                PIC X(8)  VALUE SPACES.
       01  WS-FOUND                     PIC X(1)  VALUE 'N'.
       01  WS-OPEN                      PIC X(1)  VALUE 'N'.
           88  WS-AMENDABLE                       VALUE 'Y'.
       01  WS-AMEND-IN                  VALUE SPACES.
           05  WS-N-QTY-TXT             PIC X(13).
           05  WS-N-LIMIT-TXT           PIC X(12).
           05  WS-N-TIF                 PIC X(3).
           05  WS-N-REASON              PIC X(40).
      *> ORDSP005 OUTPUT
       01  Q-REQUEST-ID                 PIC X(36) VALUE SPACES.
       01  Q-STATUS                     PIC X(2).
       01  Q-ACCOUNT-NO                 PIC X(10).
       01  Q-SIDE                       PIC X(2).
       01  Q-SECURITY-ID                PIC X(12).
       01  Q-QTY                        PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  Q-ORDER-TYPE                 PIC X(2).
       01  Q-LIMIT-PX                   PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  Q-TIF                        PIC X(3).
       01  Q-CREATED-TS                 PIC X(26).
      *> ORDSP002 / ORDSP003 PARAMETERS
       01  U-REQUEST-ID                 PIC X(36).
       01  U-QTY                        PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  U-LIMIT-PX                   PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  U-TIF                        PIC X(3).
       01  U-REASON                     PIC X(40).
       01  U-STATUS                     PIC X(2).
       01  SP-RESULT-CODE               PIC X(4).
       01  SP-RESULT-MSG                PIC X(200).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
      *>       OE02 NEEDS AN ORDER: TYPED DIRECTLY, START AT THE MENU
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               MOVE 'ORDO0200' TO OC-FROM-PGM
               MOVE 'OE02 NEEDS AN ORDER ID - USE OPTION 3' TO OC-MSG
               EXEC CICS XCTL PROGRAM('ORDO0000')
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
           END-IF
           MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
           IF NOT OC-VALID
               EXEC CICS ABEND ABCODE('OCA1') END-EXEC
           END-IF
           IF OC-RETURN-PGM = SPACES
               MOVE 'ORDO0000' TO OC-RETURN-PGM
           END-IF
           IF OC-FROM-PGM NOT = 'ORDO0200'
               MOVE SPACE TO OC-STATE
               PERFORM 3000-READ-ORDER
               PERFORM 4000-SEND
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ORDO0200' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE02')
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
           END-EXEC.

       2000-PROCESS-KEY.
           IF EIBAID NOT = DFHPF11
      *>       ANY KEY BUT A SECOND PF11 DISARMS A PENDING CANCEL
               IF OC-STATE = 'C'
                   MOVE 'CANCEL NOT CONFIRMED' TO OC-MSG
               END-IF
               MOVE SPACE TO OC-STATE
           END-IF
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ORDO0200' TO OC-FROM-PGM
               EXEC CICS XCTL PROGRAM(OC-RETURN-PGM)
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 3000-READ-ORDER
               IF OC-MSG = SPACES
                   MOVE 'ORDER RE-READ' TO OC-MSG
               END-IF
               PERFORM 4000-SEND
             WHEN DFHPF5
               PERFORM 5000-AMEND
               PERFORM 4000-SEND
             WHEN DFHPF11
               PERFORM 6000-CANCEL
               PERFORM 4000-SEND
             WHEN DFHPF6
               MOVE 'ORDO0200' TO OC-FROM-PGM OC-RETURN-PGM
               MOVE SPACES TO OC-STATE
               EXEC CICS XCTL PROGRAM('ORDO0600')
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF3 PF5 PF6 PF11' TO OC-MSG
               PERFORM 3000-READ-ORDER
               PERFORM 4000-SEND
           END-EVALUATE.

      *----------------------------------------------------------------*
      * ORDSP005 INTO Q-*; WS-AMENDABLE FOR NW / SA / RT               *
      *----------------------------------------------------------------*
       3000-READ-ORDER.
           MOVE 'N' TO WS-FOUND WS-OPEN
           MOVE SPACES TO Q-STATUS Q-ACCOUNT-NO Q-SIDE Q-SECURITY-ID
                          Q-ORDER-TYPE Q-TIF Q-CREATED-TS
                          SP-RESULT-CODE SP-RESULT-MSG
           MOVE 0 TO Q-QTY Q-LIMIT-PX
           CALL 'ORDSP005' USING Q-REQUEST-ID OC-ORDER-ID Q-STATUS
                Q-ACCOUNT-NO Q-SIDE Q-SECURITY-ID Q-QTY Q-ORDER-TYPE
                Q-LIMIT-PX Q-TIF Q-CREATED-TS SP-RESULT-CODE
                SP-RESULT-MSG
           END-CALL
           EVALUATE SP-RESULT-CODE
             WHEN '0000'
               MOVE 'Y' TO WS-FOUND
               IF Q-STATUS = 'NW' OR Q-STATUS = 'SA' OR Q-STATUS = 'RT'
                   MOVE 'Y' TO WS-OPEN
               END-IF
             WHEN '1404'
               STRING 'ORDER ' OC-ORDER-ID ' NOT FOUND'
                      DELIMITED BY SIZE INTO OC-MSG
             WHEN OTHER
               STRING SP-RESULT-CODE ' ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
           END-EVALUATE.

      *----------------------------------------------------------------*
      * SCREEN                                                         *
      *----------------------------------------------------------------*
       4000-SEND.
           MOVE LOW-VALUES TO ORDM02AO
           MOVE WS-USERID TO USERIDO
           MOVE OC-ORDER-ID TO ORDIDO
           IF WS-FOUND = 'Y'
               MOVE Q-STATUS TO STATO
               EVALUATE Q-STATUS
                 WHEN 'NW' MOVE 'NEW - AWAITING PRE-TRADE CHECKS'
                                TO STDESCO
                 WHEN 'SA' MOVE 'SUITABILITY ACCEPTED' TO STDESCO
                 WHEN 'SR' MOVE 'SUITABILITY REJECTED (FINAL)'
                                TO STDESCO
                 WHEN 'RT' MOVE 'ROUTED TO THE VENUE' TO STDESCO
                 WHEN 'PF' MOVE 'PARTIALLY FILLED (TRD)' TO STDESCO
                 WHEN 'FL' MOVE 'FILLED (TRD)' TO STDESCO
                 WHEN 'CX' MOVE 'CANCELLED (FINAL)' TO STDESCO
               END-EVALUATE
               MOVE Q-ACCOUNT-NO TO ACCTO
               MOVE Q-SIDE TO SIDEO
               MOVE Q-SECURITY-ID TO SECIDO
               MOVE Q-QTY TO WS-QTY-ED
               MOVE WS-QTY-ED TO QTYO
               MOVE Q-ORDER-TYPE TO OTYPEO
               IF Q-LIMIT-PX NOT = 0
                   MOVE Q-LIMIT-PX TO WS-LIMIT-ED
                   MOVE WS-LIMIT-ED TO LIMITO
               END-IF
               MOVE Q-TIF TO TIFO
               MOVE Q-CREATED-TS TO CREATEDO
           END-IF
           IF WS-AMENDABLE
      *>       A REJECTED AMENDMENT KEEPS WHAT WAS TYPED
               MOVE WS-N-QTY-TXT TO NQTYO
               MOVE WS-N-LIMIT-TXT TO NLIMITO
               MOVE WS-N-TIF TO NTIFO
               MOVE WS-N-REASON TO REASONO
               MOVE 'PF5=AMEND PF11=CANCEL PF6=WARNINGS PF3=RETURN'
                 TO KEYSO
               IF OC-STATE = 'C'
                   MOVE 'PF11=CONFIRM CANCEL  ANY OTHER KEY=KEEP ORDER'
                        TO KEYSO
               END-IF
           ELSE
               MOVE DFHBMPRO TO NQTYA NLIMITA NTIFA REASONA
               MOVE 'ENTER=REFRESH  PF3=RETURN' TO KEYSO
               IF WS-FOUND = 'Y' AND OC-MSG = SPACES
                   MOVE 'ORDER IS NOT AMENDABLE OR CANCELLABLE IN THIS'
                        TO OC-MSG
                   MOVE ' STATUS' TO OC-MSG(46:7)
               END-IF
           END-IF
           EVALUATE WS-CURSOR-FLD
             WHEN 'NQTY'   MOVE -1 TO NQTYL
             WHEN 'NLIMIT' MOVE -1 TO NLIMITL
             WHEN 'NTIF'   MOVE -1 TO NTIFL
             WHEN 'REASON' MOVE -1 TO REASONL
           END-EVALUATE
           MOVE OC-MSG TO MSGO
           MOVE WS-MSG2 TO MSG2O
           MOVE SPACES TO OC-MSG
           IF WS-CURSOR-FLD = SPACES
               EXEC CICS SEND MAP('ORDM02A') MAPSET('ORDM0200') ERASE
               END-EXEC
           ELSE
               EXEC CICS SEND MAP('ORDM02A') MAPSET('ORDM0200') ERASE
                    CURSOR END-EXEC
           END-IF.

      *----------------------------------------------------------------*
      * PF5 AMEND                                                      *
      *----------------------------------------------------------------*
       5000-AMEND.
           MOVE SPACES TO WS-AMEND-IN
           EXEC CICS RECEIVE MAP('ORDM02A') MAPSET('ORDM0200')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0
               IF NQTYL > 0
                   MOVE NQTYI TO WS-N-QTY-TXT
               END-IF
               IF NLIMITL > 0
                   MOVE NLIMITI TO WS-N-LIMIT-TXT
               END-IF
               IF NTIFL > 0
                   MOVE FUNCTION UPPER-CASE(NTIFI) TO WS-N-TIF
               END-IF
               IF REASONL > 0
                   MOVE REASONI TO WS-N-REASON
               END-IF
           END-IF
           PERFORM 3000-READ-ORDER
           IF NOT WS-AMENDABLE
               EXIT PARAGRAPH
           END-IF
           MOVE 0 TO U-QTY U-LIMIT-PX
           MOVE SPACES TO U-TIF
           EVALUATE TRUE
             WHEN WS-N-QTY-TXT = SPACES AND WS-N-LIMIT-TXT = SPACES
                  AND WS-N-TIF = SPACES
               MOVE 'NOTHING TO AMEND - ENTER A NEW QTY, LIMIT OR TIF'
                    TO OC-MSG
               MOVE 'NQTY' TO WS-CURSOR-FLD
             WHEN WS-N-QTY-TXT NOT = SPACES
                  AND FUNCTION TEST-NUMVAL(WS-N-QTY-TXT) NOT = 0
               MOVE 'NEW QUANTITY IS NOT NUMERIC' TO OC-MSG
               MOVE 'NQTY' TO WS-CURSOR-FLD
             WHEN WS-N-LIMIT-TXT NOT = SPACES
                  AND FUNCTION TEST-NUMVAL(WS-N-LIMIT-TXT) NOT = 0
               MOVE 'NEW LIMIT IS NOT NUMERIC' TO OC-MSG
               MOVE 'NLIMIT' TO WS-CURSOR-FLD
             WHEN WS-N-TIF NOT = SPACES AND WS-N-TIF NOT = 'DAY'
                  AND WS-N-TIF NOT = 'GTC' AND WS-N-TIF NOT = 'IOC'
               MOVE 'NEW TIF MUST BE DAY, GTC OR IOC' TO OC-MSG
               MOVE 'NTIF' TO WS-CURSOR-FLD
             WHEN WS-N-REASON = SPACES
               MOVE 'A REASON IS REQUIRED FOR AN AMENDMENT' TO OC-MSG
               MOVE 'REASON' TO WS-CURSOR-FLD
           END-EVALUATE
           IF WS-CURSOR-FLD NOT = SPACES
               EXIT PARAGRAPH
           END-IF
           IF WS-N-QTY-TXT NOT = SPACES
               COMPUTE WS-NUM = FUNCTION NUMVAL(WS-N-QTY-TXT)
               IF WS-NUM NOT > 0
                   MOVE 'NEW QUANTITY MUST BE GREATER THAN ZERO'
                        TO OC-MSG
                   MOVE 'NQTY' TO WS-CURSOR-FLD
                   EXIT PARAGRAPH
               END-IF
               MOVE WS-NUM TO U-QTY
           END-IF
           IF WS-N-LIMIT-TXT NOT = SPACES
               COMPUTE WS-NUM = FUNCTION NUMVAL(WS-N-LIMIT-TXT)
               MOVE WS-NUM TO U-LIMIT-PX
           END-IF
           MOVE WS-N-TIF TO U-TIF
           MOVE WS-N-REASON TO U-REASON
           PERFORM 7000-REQUEST-ID
           MOVE SPACES TO U-STATUS SP-RESULT-CODE SP-RESULT-MSG
           CALL 'ORDSP002' USING U-REQUEST-ID OC-ORDER-ID U-QTY
                U-LIMIT-PX U-TIF WS-USERID U-REASON U-STATUS
                SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           PERFORM 7100-RESULT
           PERFORM 3000-READ-ORDER.

      *----------------------------------------------------------------*
      * PF11 CANCEL (ARM, THEN CONFIRM)                                *
      *----------------------------------------------------------------*
       6000-CANCEL.
           PERFORM 3000-READ-ORDER
           IF NOT WS-AMENDABLE
               MOVE SPACE TO OC-STATE
               EXIT PARAGRAPH
           END-IF
           IF OC-STATE NOT = 'C'
               MOVE 'C' TO OC-STATE
               STRING 'PRESS PF11 AGAIN TO CANCEL ORDER ' OC-ORDER-ID
                      DELIMITED BY SIZE INTO OC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE SPACE TO OC-STATE
           MOVE 'CANCELLED ON OE02' TO U-REASON
           EXEC CICS RECEIVE MAP('ORDM02A') MAPSET('ORDM0200')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP = 0 AND REASONL > 0
               MOVE REASONI TO U-REASON
           END-IF
           PERFORM 7000-REQUEST-ID
           MOVE SPACES TO U-STATUS SP-RESULT-CODE SP-RESULT-MSG
           CALL 'ORDSP003' USING U-REQUEST-ID OC-ORDER-ID WS-USERID
                U-REASON U-STATUS SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           PERFORM 7100-RESULT
           PERFORM 3000-READ-ORDER.

       7000-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO U-REQUEST-ID
      *>       TIME FIRST (YYMMDDHHMMSShh): ORDSP002/003 DERIVE THE
      *>       EVENT ID FROM REQUEST ID(1:19), AND TASK NUMBERS RESTART
      *>       WITH EACH REGION, SO THE TIME MUST COME FIRST
           STRING WS-NOW(3:14) WS-TASKN EIBTRMID
                  DELIMITED BY SIZE INTO U-REQUEST-ID.

       7100-RESULT.
           IF SP-RESULT-CODE = '0000'
               MOVE SP-RESULT-MSG TO OC-MSG
               MOVE SP-RESULT-MSG(80:79) TO WS-MSG2
               MOVE SPACES TO WS-AMEND-IN
           ELSE
               STRING 'REJECTED ' SP-RESULT-CODE ': ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
               MOVE SP-RESULT-MSG(65:79) TO WS-MSG2
           END-IF.
