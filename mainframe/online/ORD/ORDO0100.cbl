      *================================================================*
      * ORDO0100 - ORDER TICKET (TRANSACTION OE01, MAP ORDM01A)        *
      * THREE-STATE PSEUDO-CONVERSATION KEPT IN ORDCOMM OC-STATE:      *
      *   EDITING   ENTER EDITS THE TICKET, THEN RUNS ORDSP004 (THE    *
      *             SAME VALIDATION/SUITABILITY AS ORDSP001, WRITES    *
      *             NOTHING). PASS -> VERIFIED; REJECT -> STAY EDITING *
      *             WITH THE RULE CODE AND MESSAGE.                    *
      *   VERIFIED  FIELDS PROTECTED. PF5 SUBMITS THROUGH ORDSP001     *
      *             (IDEMPOTENT REQUEST ID PER SUBMIT); PF12 UNLOCKS.  *
      *   SUBMITTED ORDER ID SHOWN; PF4 STARTS A NEW TICKET FOR THE    *
      *             SAME ACCOUNT.                                      *
      * PF3 RETURNS (XCTL) TO OC-RETURN-PGM, CLEAR RESETS THE TICKET.  *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ORDO0100.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ORDCOMM.
       COPY ORDM0100.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-ERR                       PIC X(1).
           88  WS-OK                              VALUE 'N'.
           88  WS-BAD                             VALUE 'Y'.
       01  WS-CURSOR-FLD                PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-QTY-ED                    PIC Z(7)9.9999.
       01  WS-LIMIT-ED                  PIC Z(4)9.999999.
       01  WS-NUM                       PIC S9(13)V9(6) COMP-3.
      *> SECOND MESSAGE LINE: THE PART OF A 200-BYTE SP MESSAGE THAT
      *> DOES NOT FIT ON LINE 21
       01  WS-MSG2                      PIC X(79) VALUE SPACES.
       01  WS-KEYS-EDIT                 PIC X(79) VALUE
           'ENTER=VERIFY  PF3=MENU  CLEAR=RESET'.
       01  WS-KEYS-VERIFIED             PIC X(79) VALUE
           'PF5=SUBMIT  PF12=CHANGE  PF3=MENU'.
       01  WS-KEYS-SUBMITTED            PIC X(79) VALUE
           'PF4=NEW TICKET  PF3=MENU'.
      *> ORDSP001 / ORDSP004 PARAMETER LIST (SEE ORDCSP01)
       01  SP-REQUEST-ID                PIC X(36).
       01  SP-ACCOUNT-NO                PIC X(10).
       01  SP-SIDE                      PIC X(2).
       01  SP-SECURITY-ID               PIC X(12).
       01  SP-QTY                       PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  SP-ORDER-TYPE                PIC X(2).
       01  SP-LIMIT-PX                  PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  SP-TIF                       PIC X(3).
       01  SP-SOLICITED                 PIC X(1).
       01  SP-ENTERED-BY                PIC X(8).
       01  SP-CHANNEL                   PIC X(2) VALUE 'CI'.
       01  SP-ORDER-ID                  PIC X(16).
       01  SP-RESULT-CODE               PIC X(4).
       01  SP-RESULT-MSG                PIC X(200).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE ORD-COMMAREA
               SET OC-VALID TO TRUE
               MOVE 'ORDO0000' TO OC-RETURN-PGM
               PERFORM 1100-NEW-TICKET
               PERFORM 1000-SEND
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ORD-COMMAREA
               IF NOT OC-VALID
                   EXEC CICS ABEND ABCODE('OCA1') END-EXEC
               END-IF
               IF OC-FROM-PGM NOT = 'ORDO0100'
                   PERFORM 1100-NEW-TICKET
                   PERFORM 1000-SEND
               ELSE
                   PERFORM 2000-PROCESS-KEY
               END-IF
           END-IF
           MOVE 'ORDO0100' TO OC-FROM-PGM
           EXEC CICS RETURN TRANSID('OE01')
                COMMAREA(ORD-COMMAREA) LENGTH(LENGTH OF ORD-COMMAREA)
           END-EXEC.

      *----------------------------------------------------------------*
      * SCREEN BUILD: TICKET FROM THE COMMAREA, PROTECTION BY STATE    *
      *----------------------------------------------------------------*
       1000-SEND.
           MOVE LOW-VALUES TO ORDM01AO
           MOVE WS-USERID TO USERIDO
           MOVE OC-ACCOUNT TO ACCTO
           MOVE OC-SIDE TO SIDEO
           MOVE OC-SECURITY TO SECIDO
           MOVE OC-QTY-TXT TO QTYO
           MOVE OC-ORDER-TYPE TO OTYPEO
           MOVE OC-LIMIT-TXT TO LIMITO
           MOVE OC-TIF TO TIFO
           MOVE OC-SOLICITED TO SOLICO
           MOVE OC-ORDER-ID TO ORDIDO
           MOVE OC-MSG(1:79) TO MSGO
           MOVE SPACES TO OC-MSG
           MOVE WS-MSG2 TO MSG2O
           EVALUATE TRUE
             WHEN OC-VERIFIED
               MOVE 'VERIFIED' TO MODEO
               MOVE WS-KEYS-VERIFIED TO KEYSO
               PERFORM 1010-PROTECT
             WHEN OC-SUBMITTED
               MOVE 'SUBMITTED' TO MODEO
               MOVE WS-KEYS-SUBMITTED TO KEYSO
               PERFORM 1010-PROTECT
             WHEN OC-HELD
               MOVE 'HELD' TO MODEO
               MOVE 'PF6=ACKNOWLEDGE WARNINGS  PF4=NEW TICKET  PF3=MENU'
                    TO KEYSO
               PERFORM 1010-PROTECT
             WHEN OTHER
               MOVE 'ENTRY' TO MODEO
               MOVE WS-KEYS-EDIT TO KEYSO
           END-EVALUATE
           EVALUATE WS-CURSOR-FLD
             WHEN 'ACCT'   MOVE -1 TO ACCTL
             WHEN 'SIDE'   MOVE -1 TO SIDEL
             WHEN 'SECID'  MOVE -1 TO SECIDL
             WHEN 'QTY'    MOVE -1 TO QTYL
             WHEN 'OTYPE'  MOVE -1 TO OTYPEL
             WHEN 'LIMIT'  MOVE -1 TO LIMITL
             WHEN 'TIF'    MOVE -1 TO TIFL
             WHEN 'SOLIC'  MOVE -1 TO SOLICL
           END-EVALUATE
           IF WS-CURSOR-FLD = SPACES
               EXEC CICS SEND MAP('ORDM01A') MAPSET('ORDM0100') ERASE
               END-EXEC
           ELSE
               EXEC CICS SEND MAP('ORDM01A') MAPSET('ORDM0100') ERASE
                    CURSOR END-EXEC
           END-IF.

       1010-PROTECT.
           MOVE DFHBMPRO TO ACCTA SIDEA SECIDA QTYA OTYPEA LIMITA
                            TIFA SOLICA.

       1100-NEW-TICKET.
           MOVE SPACES TO OC-STATE OC-ORDER-ID OC-SIDE OC-SECURITY
                          OC-ORDER-TYPE OC-TIF OC-SOLICITED
                          OC-QTY-TXT OC-LIMIT-TXT
           MOVE 0 TO OC-QTY OC-LIMIT
           MOVE 'DAY' TO OC-TIF
           MOVE 'U' TO OC-SOLICITED
           MOVE SPACES TO WS-CURSOR-FLD.

      *----------------------------------------------------------------*
      * KEY DISPATCH BY STATE                                          *
      *----------------------------------------------------------------*
       2000-PROCESS-KEY.
           MOVE SPACES TO WS-CURSOR-FLD
           EVALUATE TRUE
             WHEN EIBAID = DFHPF3
               IF OC-RETURN-PGM = SPACES
                   MOVE 'ORDO0000' TO OC-RETURN-PGM
               END-IF
               MOVE 'ORDO0100' TO OC-FROM-PGM
               EXEC CICS XCTL PROGRAM(OC-RETURN-PGM)
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN EIBAID = DFHCLEAR
               PERFORM 1100-NEW-TICKET
               MOVE 'TICKET RESET' TO OC-MSG
               PERFORM 1000-SEND
             WHEN EIBAID = DFHENTER AND OC-EDITING
               PERFORM 3000-EDIT-VERIFY
               PERFORM 1000-SEND
             WHEN EIBAID = DFHENTER AND OC-VERIFIED
               MOVE 'TICKET VERIFIED - PF5 TO SUBMIT, PF12 TO CHANGE'
                    TO OC-MSG
               PERFORM 1000-SEND
             WHEN EIBAID = DFHPF12 AND OC-VERIFIED
               SET OC-EDITING TO TRUE
               MOVE 'TICKET UNLOCKED FOR CHANGE' TO OC-MSG
               PERFORM 1000-SEND
             WHEN EIBAID = DFHPF5 AND OC-VERIFIED
               PERFORM 4000-SUBMIT
               PERFORM 1000-SEND
             WHEN EIBAID = DFHPF5
               MOVE 'VERIFY THE TICKET FIRST (ENTER)' TO OC-MSG
               PERFORM 1000-SEND
             WHEN EIBAID = DFHPF4 AND (OC-SUBMITTED OR OC-HELD)
               PERFORM 1100-NEW-TICKET
               MOVE 'NEW TICKET' TO OC-MSG
               PERFORM 1000-SEND
             WHEN EIBAID = DFHPF6 AND OC-HELD
               MOVE 'ORDO0100' TO OC-FROM-PGM OC-RETURN-PGM
               MOVE SPACES TO OC-STATE
               EXEC CICS XCTL PROGRAM('ORDO0600')
                    COMMAREA(ORD-COMMAREA)
                    LENGTH(LENGTH OF ORD-COMMAREA) END-EXEC
             WHEN OC-SUBMITTED OR OC-HELD
               IF OC-HELD
                   MOVE 'HELD - PF6 ACKNOWLEDGE WARNINGS, PF4 NEW'
                        TO OC-MSG
               ELSE
                   MOVE 'ORDER SUBMITTED - PF4 NEW TICKET, PF3 MENU'
                        TO OC-MSG
               END-IF
               PERFORM 1000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY FOR THIS SCREEN' TO OC-MSG
               PERFORM 1000-SEND
           END-EVALUATE.

      *----------------------------------------------------------------*
      * EDIT: MERGE MODIFIED FIELDS, SCREEN-LEVEL CHECKS, THEN ORDSP004*
      *----------------------------------------------------------------*
       3000-EDIT-VERIFY.
           EXEC CICS RECEIVE MAP('ORDM01A') MAPSET('ORDM0100')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0 AND OC-ACCOUNT = SPACES
               MOVE 'ENTER THE ORDER DETAILS' TO OC-MSG
               MOVE 'ACCT' TO WS-CURSOR-FLD
               EXIT PARAGRAPH
           END-IF
           IF WS-RESP = 0
               PERFORM 3100-MERGE
           END-IF
           SET WS-OK TO TRUE
           PERFORM 3200-FIELD-CHECKS
           IF WS-BAD
               EXIT PARAGRAPH
           END-IF
           PERFORM 3300-LOAD-SP-PARMS
           CALL 'ORDSP004' USING SP-REQUEST-ID SP-ACCOUNT-NO SP-SIDE
                SP-SECURITY-ID SP-QTY SP-ORDER-TYPE SP-LIMIT-PX
                SP-TIF SP-SOLICITED SP-ENTERED-BY SP-CHANNEL
                SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           IF SP-RESULT-CODE = '0000'
               SET OC-VERIFIED TO TRUE
               MOVE SP-RESULT-MSG TO OC-MSG
               MOVE SP-RESULT-MSG(80:79) TO WS-MSG2
           ELSE
               STRING 'REJECTED ' SP-RESULT-CODE ': ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
               MOVE SP-RESULT-MSG(65:79) TO WS-MSG2
           END-IF.

       3100-MERGE.
           IF ACCTL > 0
               MOVE FUNCTION UPPER-CASE(ACCTI) TO OC-ACCOUNT
           END-IF
           IF SIDEL > 0
               MOVE FUNCTION UPPER-CASE(SIDEI) TO OC-SIDE
           END-IF
           IF SECIDL > 0
               MOVE FUNCTION UPPER-CASE(SECIDI) TO OC-SECURITY
           END-IF
           IF QTYL > 0
               MOVE QTYI TO OC-QTY-TXT
           END-IF
           IF OTYPEL > 0
               MOVE FUNCTION UPPER-CASE(OTYPEI) TO OC-ORDER-TYPE
           END-IF
           IF LIMITL > 0
               MOVE LIMITI TO OC-LIMIT-TXT
           END-IF
           IF TIFL > 0
               MOVE FUNCTION UPPER-CASE(TIFI) TO OC-TIF
           END-IF
           IF SOLICL > 0
               MOVE FUNCTION UPPER-CASE(SOLICI) TO OC-SOLICITED
           END-IF.

      *> FIRST FAILING FIELD WINS: MESSAGE + CURSOR ON THAT FIELD
       3200-FIELD-CHECKS.
           EVALUATE TRUE
             WHEN OC-ACCOUNT = SPACES
               MOVE 'ACCOUNT IS REQUIRED' TO OC-MSG
               MOVE 'ACCT' TO WS-CURSOR-FLD
             WHEN OC-SIDE NOT = 'B' AND OC-SIDE NOT = 'S'
                  AND OC-SIDE NOT = 'SS'
               MOVE 'SIDE MUST BE B, S OR SS' TO OC-MSG
               MOVE 'SIDE' TO WS-CURSOR-FLD
             WHEN OC-SECURITY = SPACES
               MOVE 'SECURITY IS REQUIRED' TO OC-MSG
               MOVE 'SECID' TO WS-CURSOR-FLD
             WHEN OC-QTY-TXT = SPACES
               MOVE 'QUANTITY IS REQUIRED' TO OC-MSG
               MOVE 'QTY' TO WS-CURSOR-FLD
             WHEN FUNCTION TEST-NUMVAL(OC-QTY-TXT) NOT = 0
               MOVE 'QUANTITY IS NOT NUMERIC' TO OC-MSG
               MOVE 'QTY' TO WS-CURSOR-FLD
             WHEN OC-ORDER-TYPE NOT = 'MK' AND OC-ORDER-TYPE NOT = 'LM'
               MOVE 'TYPE MUST BE MK (MARKET) OR LM (LIMIT)' TO OC-MSG
               MOVE 'OTYPE' TO WS-CURSOR-FLD
             WHEN OC-LIMIT-TXT NOT = SPACES
                  AND FUNCTION TEST-NUMVAL(OC-LIMIT-TXT) NOT = 0
               MOVE 'LIMIT PRICE IS NOT NUMERIC' TO OC-MSG
               MOVE 'LIMIT' TO WS-CURSOR-FLD
             WHEN OC-TIF NOT = 'DAY' AND OC-TIF NOT = 'GTC'
                  AND OC-TIF NOT = 'IOC'
               MOVE 'TIF MUST BE DAY, GTC OR IOC' TO OC-MSG
               MOVE 'TIF' TO WS-CURSOR-FLD
             WHEN OC-SOLICITED NOT = 'S' AND OC-SOLICITED NOT = 'U'
               MOVE 'SOLICITED MUST BE S OR U' TO OC-MSG
               MOVE 'SOLIC' TO WS-CURSOR-FLD
           END-EVALUATE
           IF WS-CURSOR-FLD NOT = SPACES
               SET WS-BAD TO TRUE
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-NUM = FUNCTION NUMVAL(OC-QTY-TXT)
           IF WS-NUM NOT > 0
               MOVE 'QUANTITY MUST BE GREATER THAN ZERO' TO OC-MSG
               MOVE 'QTY' TO WS-CURSOR-FLD
               SET WS-BAD TO TRUE
               EXIT PARAGRAPH
           END-IF
           MOVE WS-NUM TO OC-QTY WS-QTY-ED
           MOVE WS-QTY-ED TO OC-QTY-TXT
           MOVE 0 TO OC-LIMIT
           IF OC-LIMIT-TXT NOT = SPACES
               COMPUTE WS-NUM = FUNCTION NUMVAL(OC-LIMIT-TXT)
               MOVE WS-NUM TO OC-LIMIT WS-LIMIT-ED
               MOVE WS-LIMIT-ED TO OC-LIMIT-TXT
           END-IF
           IF OC-ORDER-TYPE = 'MK' AND OC-LIMIT NOT = 0
               MOVE 'NO LIMIT PRICE ON A MARKET ORDER' TO OC-MSG
               MOVE 'LIMIT' TO WS-CURSOR-FLD
               SET WS-BAD TO TRUE
           END-IF.

       3300-LOAD-SP-PARMS.
           MOVE SPACES TO SP-REQUEST-ID SP-ORDER-ID SP-RESULT-CODE
                          SP-RESULT-MSG
           MOVE OC-ACCOUNT TO SP-ACCOUNT-NO
           MOVE OC-SIDE TO SP-SIDE
           MOVE OC-SECURITY TO SP-SECURITY-ID
           MOVE OC-QTY TO SP-QTY
           MOVE OC-ORDER-TYPE TO SP-ORDER-TYPE
           MOVE OC-LIMIT TO SP-LIMIT-PX
           MOVE OC-TIF TO SP-TIF
           MOVE OC-SOLICITED TO SP-SOLICITED
           MOVE WS-USERID TO SP-ENTERED-BY.

      *----------------------------------------------------------------*
      * SUBMIT: ORDSP001 WITH A REQUEST ID UNIQUE PER PRESS OF PF5     *
      *----------------------------------------------------------------*
       4000-SUBMIT.
           PERFORM 3300-LOAD-SP-PARMS
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           STRING 'CICS-' EIBTRMID '-' WS-NOW(1:16) '-' WS-TASKN
                  DELIMITED BY SIZE INTO SP-REQUEST-ID
           CALL 'ORDSP001' USING SP-REQUEST-ID SP-ACCOUNT-NO SP-SIDE
                SP-SECURITY-ID SP-QTY SP-ORDER-TYPE SP-LIMIT-PX
                SP-TIF SP-SOLICITED SP-ENTERED-BY SP-CHANNEL
                SP-ORDER-ID SP-RESULT-CODE SP-RESULT-MSG
           END-CALL
           IF SP-RESULT-CODE = '0000'
               SET OC-SUBMITTED TO TRUE
               IF SP-RESULT-MSG(45:4) = 'HELD'
      *>          ORDSP001: '... ACCEPTED STATUS NW - HELD FOR
      *>          ACKNOWLEDGEMENT (ORDSP007): <rules>'
                   SET OC-HELD TO TRUE
               END-IF
               MOVE SP-ORDER-ID TO OC-ORDER-ID
               MOVE SP-RESULT-MSG TO OC-MSG
               MOVE SP-RESULT-MSG(80:79) TO WS-MSG2
           ELSE
               SET OC-EDITING TO TRUE
               STRING 'REJECTED ' SP-RESULT-CODE ': ' SP-RESULT-MSG
                      DELIMITED BY SIZE INTO OC-MSG
               MOVE SP-RESULT-MSG(65:79) TO WS-MSG2
           END-IF.
