      *================================================================*
      * CLIPALRT - WRITE ONE KYC/AML ALERT OR WORKLIST RECORD          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER SETS AL-ALERT-TYPE, AL-RULE-ID, AL-SCORE, AL-DETAIL,    *
      * AL-DUE-DATE; BRANCH/ADVISOR COME FROM THE CLIENT'S FIRST       *
      * ACCOUNT (8060-CLIENT-SUMMARY). NEEDS ALERT-FILE / ALERT-REC.   *
      *================================================================*
       8600-WRITE-ALERT.
           PERFORM 8060-CLIENT-SUMMARY
           MOVE WS-FIRST-BRANCH  TO AL-BRANCH
           MOVE WS-FIRST-ADVISOR TO AL-ADVISOR-ID
           MOVE CC-CLIENT-ID     TO AL-CLIENT-ID
           MOVE SPACES           TO AL-ACCOUNT-NO
           PERFORM VARYING WS-AX FROM 1 BY 1 UNTIL WS-AX > WS-ACT-N
               IF AT-CLIENT(WS-AX) = CC-CLIENT-ID
                   MOVE AT-ACCOUNT(WS-AX) TO AL-ACCOUNT-NO
                   MOVE WS-ACT-N TO WS-AX
               END-IF
           END-PERFORM
           MOVE RX-BUS-DATE      TO AL-BUS-DATE
           MOVE RX-RUN-ID        TO AL-RUN-ID
           WRITE ALERT-REC FROM CLI-ALERT-REC
           ADD 1 TO WS-WRITE-CNT
           DISPLAY WS-PGM-ID ' ALERT ' AL-ALERT-TYPE ' ' AL-CLIENT-ID
                   ' ' AL-RULE-ID ' ' AL-DETAIL(1:50)
           INITIALIZE CLI-ALERT-REC.
