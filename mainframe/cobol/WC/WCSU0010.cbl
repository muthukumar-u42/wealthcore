      *================================================================*
      * PROGRAM : WCSU0010                                             *
      * TITLE   : COMMON TRADE RECORD STAGE STAMP + STATE VALIDATION    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY EVERY STAGE THAT WRITES A WCTRDREC SECTION.           *
      *   - VALIDATES THE STATUS TRANSITION (VOLUME 01 SECTION 4)      *
      *   - INCREMENTS TR-UPD-SEQ (OPTIMISTIC LOCK)                    *
      *   - APPENDS AN AUDIT STAMP, WRAPPING AT 12 OCCURRENCES          *
      * RULES: CTR-BR-001, CTR-BR-002, CTR-BR-003, CTR-BR-023           *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCSU0010.
       AUTHOR. TERRAFORTUNA TECHNOLOGIES.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-CUR                       PIC X(2).
       01  WS-NEW                       PIC X(2).
       01  WS-ALLOWED                   PIC X(1).
           88  TRANSITION-OK                VALUE 'Y'.
       01  WS-USED                      PIC S9(4) COMP.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-KEEP-STATUS               PIC X(1).
       01  WS-POST-BK-STATES            PIC X(40) VALUE
           'BKCFISSTFDBILOLRLICMJPFAPAMTBR          '.
       01  WS-POST-BK-TBL REDEFINES WS-POST-BK-STATES.
           05  WS-PBK                   PIC X(2) OCCURS 20 TIMES.
       01  WS-IN-POST-BK                PIC X(1).
       LINKAGE SECTION.
       COPY WCSTMLNK.
       COPY WCTRDREC.
       PROCEDURE DIVISION USING WC-STAMP-PARMS WC-TRADE-RECORD.
       0000-MAIN.
           MOVE '00'  TO SP-RESULT
           MOVE 'N'   TO SP-HIST-OUT WS-KEEP-STATUS
           MOVE TR-CURR-STATUS TO WS-CUR
           MOVE SP-NEW-STATUS  TO WS-NEW
           PERFORM 1000-CHECK-TRANSITION
           IF NOT TRANSITION-OK
               MOVE '03' TO SP-RESULT
               GOBACK
           END-IF
           IF SP-CHECK-ONLY = 'Y'
               GOBACK
           END-IF
           PERFORM 2000-APPLY-HEADER
           PERFORM 3000-APPEND-AUDIT
           GOBACK.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-003 STATUS TRANSITIONS ARE VALIDATED AGAINST THE
      *> STATE TABLE. POS/GLX/FEE/ADV/CSH MAY RUN IN PARALLEL AFTER BK,
      *> SO THE CHECK IS ON STAGE-SECTION ORDER, NOT WALL-CLOCK ORDER.
      *----------------------------------------------------------------*
       1000-CHECK-TRANSITION.
           MOVE 'N' TO WS-ALLOWED WS-IN-POST-BK
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 20
               IF WS-PBK(WS-I) = WS-CUR AND WS-CUR NOT = SPACES
                   MOVE 'Y' TO WS-IN-POST-BK
               END-IF
           END-PERFORM
           EVALUATE TRUE
      *        TERMINAL STATES
               WHEN WS-CUR = 'SR' OR WS-CUR = 'CL'
                   MOVE 'N' TO WS-ALLOWED
      *> RULE CTR-BR-023 STREET LEG OF A CANCELLED TRADE STAYS WITH STL
               WHEN WS-CUR = 'CX'
                   IF SP-STAGE = 'STL' AND
                      (WS-NEW = 'FD' OR 'BI' OR 'ST')
                       MOVE 'Y' TO WS-ALLOWED WS-KEEP-STATUS
                   END-IF
      *            ADV CLAWBACK, GLX MIRROR AND REC CLOSE ARE RECORDED ON
      *            THE CANCELLED ORIGINAL WITHOUT CHANGING ITS STATUS
                   IF (SP-STAGE = 'ADV' AND WS-NEW = 'PA') OR
                      (SP-STAGE = 'GLX' AND WS-NEW = 'JP') OR
                      (SP-STAGE = 'REC' AND WS-NEW = 'CL')
                       MOVE 'Y' TO WS-ALLOWED WS-KEEP-STATUS
                   END-IF
               WHEN WS-NEW = 'NW'
                   IF WS-CUR = SPACES OR LOW-VALUES
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'SA' OR WS-NEW = 'SR'
                   IF WS-CUR = 'NW' MOVE 'Y' TO WS-ALLOWED END-IF
               WHEN WS-NEW = 'RT'
                   IF WS-CUR = 'SA' MOVE 'Y' TO WS-ALLOWED END-IF
               WHEN WS-NEW = 'PF' OR WS-NEW = 'FL'
                   IF WS-CUR = 'RT' OR WS-CUR = 'PF'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
      *> RULE CTR-BR-021 A REVERSAL RECORD IS BORN BOOKED (TRDB6100)
               WHEN WS-NEW = 'BK'
                   IF WS-CUR = 'FL' MOVE 'Y' TO WS-ALLOWED END-IF
                   IF (WS-CUR = SPACES OR LOW-VALUES) AND
                      TR-REVERSAL-IND NOT = 'N'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'CF'
                   IF WS-IN-POST-BK = 'Y' AND TR-CONFIRM-STATUS
                      NOT = 'G'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'IS'
      *            STL SETS SETTLE DATE + PE BEFORE IT STAMPS IS
                   IF WS-IN-POST-BK = 'Y' AND
                      (TR-STL-STATUS = SPACES OR TR-STL-STATUS = 'PE')
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'ST' OR WS-NEW = 'FD'
                   IF TR-STL-STATUS = 'PE' OR TR-STL-STATUS = 'FL'
                      OR TR-STL-STATUS = 'BI'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'BI'
                   IF TR-STL-STATUS = 'FL' MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'LO' OR 'LR' OR 'LI' OR 'JP' OR 'FA'
                                OR 'PA' OR 'CM'
                   IF WS-IN-POST-BK = 'Y'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'MT' OR WS-NEW = 'BR'
                   IF TR-STL-STATUS = 'ST' AND WS-IN-POST-BK = 'Y'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'CL'
                   IF WS-CUR = 'MT' OR WS-CUR = 'PA'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
      *> RULE CTR-BR-021 A REVERSAL HAS NO STREET LEG; REC CLOSES IT
      *> WITH ITS CANCELLED ORIGINAL
                   IF TR-REVERSAL-IND = 'C' AND SP-STAGE = 'REC'
                      AND WS-IN-POST-BK = 'Y'
                       MOVE 'Y' TO WS-ALLOWED
                   END-IF
               WHEN WS-NEW = 'CX'
                   MOVE 'Y' TO WS-ALLOWED
               WHEN OTHER
                   MOVE 'N' TO WS-ALLOWED
           END-EVALUATE.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-001 EVERY STAGE WRITE INCREMENTS TR-UPD-SEQ
      *----------------------------------------------------------------*
       2000-APPLY-HEADER.
           ADD 1 TO TR-UPD-SEQ
           MOVE SP-STAGE      TO TR-CURR-STAGE
           IF WS-KEEP-STATUS NOT = 'Y'
               MOVE SP-NEW-STATUS TO TR-CURR-STATUS
           END-IF
           MOVE SP-BUS-DATE   TO TR-BUS-DATE
           MOVE SP-TIMESTAMP  TO TR-LAST-UPD-TS.
      *----------------------------------------------------------------*
      *> RULE CTR-BR-002 APPEND AUDIT STAMP; WHEN ALL 12 SLOTS ARE USED
      *> THE OLDEST IS HANDED BACK (SP-HIST-STAMP) FOR WC_TRADE_AUDIT_
      *> HIST, THE SLOTS SHIFT UP AND THE NEW STAMP GOES IN SLOT 12.
      *----------------------------------------------------------------*
       3000-APPEND-AUDIT.
           MOVE 0 TO WS-USED
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 12
               IF TR-AUD-STAGE(WS-I) NOT = SPACES AND
                  TR-AUD-STAGE(WS-I) NOT = LOW-VALUES
                   MOVE WS-I TO WS-USED
               END-IF
           END-PERFORM
           IF WS-USED >= 12
               MOVE TR-AUDIT-TRAIL(1) TO SP-HIST-STAMP
               MOVE 'Y' TO SP-HIST-OUT
               PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 11
                   MOVE TR-AUDIT-TRAIL(WS-I + 1)
                     TO TR-AUDIT-TRAIL(WS-I)
               END-PERFORM
               MOVE 12 TO WS-I
           ELSE
               COMPUTE WS-I = WS-USED + 1
           END-IF
           MOVE SP-STAGE      TO TR-AUD-STAGE(WS-I)
           MOVE SP-NEW-STATUS TO TR-AUD-STATUS(WS-I)
           MOVE SP-TIMESTAMP  TO TR-AUD-TS(WS-I)
           MOVE SP-BUS-DATE   TO TR-AUD-BUS-DATE(WS-I)
           MOVE SP-RUN-ID     TO TR-AUD-RUN-ID(WS-I)
           MOVE SP-JOB        TO TR-AUD-JOB(WS-I)
           MOVE SP-PROGRAM    TO TR-AUD-PGM(WS-I)
           MOVE SP-CTL-COUNT  TO TR-AUD-CTL-CNT(WS-I)
           MOVE SP-CTL-AMOUNT TO TR-AUD-CTL-AMT(WS-I).
