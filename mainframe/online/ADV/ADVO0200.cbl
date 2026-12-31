      *================================================================*
      * ADVO0200 - TEAM / REP CODE MAINTENANCE AD02 (MAP ADVM02A)      *
      * ACTION R REP CODE, T TEAM, M MEMBER. PF5 CALLS ADVSP003.       *
      * ADV-BR-004: A TEAM REP CODE CREDITS A TEAM POOL DISTRIBUTED    *
      * BY THE MEMBER PERCENTAGES.                                     *
      * PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0200.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ADVCOMM.
       COPY ADVM0200.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-ACT                       PIC X(1).
       01  WS-REP                       PIC X(8).
       01  WS-OTYP                      PIC X(1).
       01  WS-OID                       PIC X(20).
       01  WS-BRANCH                    PIC X(6).
       01  WS-TEAM                      PIC X(8).
       01  WS-TNAME                     PIC X(40).
       01  WS-ADV                       PIC X(8).
       01  WS-PCT                       PIC X(12).
       01  S-REQUEST-ID                 PIC X(36).
       01  S-ACTION                     PIC X(1).
       01  S-REP-CODE                   PIC X(8).
       01  S-OWNER-TYPE                 PIC X(1).
       01  S-OWNER-ID                   PIC X(20).
       01  S-BRANCH                     PIC X(6).
       01  S-TEAM-ID                    PIC X(8).
       01  S-TEAM-NAME                  PIC X(40).
       01  S-ADVISOR-ID                 PIC X(8).
       01  S-MEMBER-PCT                 PIC X(12).
       01  S-USER                       PIC X(8).
       01  S-RESULT-ID                  PIC X(20).
       01  S-STATUS                     PIC X(8).
       01  S-RESULT-CODE                PIC X(4).
       01  S-RESULT-MSG                 PIC X(200).
       LINKAGE SECTION.
       01  DFHCOMMAREA                  PIC X(600).
       PROCEDURE DIVISION.
       0000-MAIN.
           EXEC CICS ASSIGN USERID(WS-USERID) END-EXEC
           IF EIBCALEN = 0
               INITIALIZE ADV-COMMAREA
               SET AC-VALID TO TRUE
           ELSE
               MOVE DFHCOMMAREA(1:EIBCALEN) TO ADV-COMMAREA
               IF NOT AC-VALID
                   EXEC CICS ABEND ABCODE('ACA1') END-EXEC
               END-IF
           END-IF
           IF AC-FROM-PGM NOT = 'ADVO0200'
               MOVE 'ACTION R REP CODE, T TEAM, M MEMBER'
                 TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0200' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD02')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0200' TO AC-FROM-PGM
               EXEC CICS XCTL PROGRAM('ADVO0100')
                    COMMAREA(ADV-COMMAREA)
                    LENGTH(LENGTH OF ADV-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               MOVE 'ENTRY NOT SAVED - PRESS PF5 TO SAVE' TO AC-MSG
               PERFORM 5000-SEND
             WHEN DFHPF5
               PERFORM 2100-RECEIVE
               PERFORM 4000-SAVE
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER PF5 PF3' TO AC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.
       2100-RECEIVE.
           EXEC CICS RECEIVE MAP('ADVM02A') MAPSET('ADVM0200')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           IF ACTL > 0 AND FUNCTION TRIM(ACTI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ACTI) TO WS-ACT
           END-IF
           IF REPL > 0 AND FUNCTION TRIM(REPI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(REPI) TO WS-REP
           END-IF
           IF OTYPL > 0 AND FUNCTION TRIM(OTYPI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(OTYPI) TO WS-OTYP
           END-IF
           IF OIDL > 0 AND FUNCTION TRIM(OIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(OIDI) TO WS-OID
           END-IF
           IF BRANCHL > 0 AND FUNCTION TRIM(BRANCHI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(BRANCHI)
                 TO WS-BRANCH
           END-IF
           IF TEAML > 0 AND FUNCTION TRIM(TEAMI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(TEAMI) TO WS-TEAM
           END-IF
           IF TNAMEL > 0 AND FUNCTION TRIM(TNAMEI) NOT = SPACES
               MOVE TNAMEI TO WS-TNAME
           END-IF
           IF ADVIDL > 0 AND FUNCTION TRIM(ADVIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ADVIDI) TO WS-ADV
           END-IF
           IF PCTL > 0 AND FUNCTION TRIM(PCTI) NOT = SPACES
               MOVE PCTI TO WS-PCT
           END-IF.
       4000-SAVE.
           PERFORM 4700-REQUEST-ID
           MOVE WS-ACT TO S-ACTION
           MOVE WS-REP TO S-REP-CODE
           MOVE WS-OTYP TO S-OWNER-TYPE
           MOVE WS-OID TO S-OWNER-ID
           MOVE WS-BRANCH TO S-BRANCH
           MOVE WS-TEAM TO S-TEAM-ID
           MOVE WS-TNAME TO S-TEAM-NAME
           MOVE WS-ADV TO S-ADVISOR-ID
           MOVE WS-PCT TO S-MEMBER-PCT
           MOVE WS-USERID TO S-USER
           MOVE SPACES TO S-RESULT-ID S-STATUS
                          S-RESULT-CODE S-RESULT-MSG
           CALL 'ADVSP003' USING S-REQUEST-ID S-ACTION S-REP-CODE
                S-OWNER-TYPE S-OWNER-ID S-BRANCH S-TEAM-ID
                S-TEAM-NAME S-ADVISOR-ID S-MEMBER-PCT S-USER
                S-RESULT-ID S-STATUS S-RESULT-CODE S-RESULT-MSG
           END-CALL
           IF S-RESULT-CODE = '0000'
               STRING 'ADVSP003: ' FUNCTION TRIM(S-RESULT-MSG)
                   DELIMITED BY SIZE INTO AC-MSG
           ELSE
               STRING 'ADVSP003 ' S-RESULT-CODE ': '
                      FUNCTION TRIM(S-RESULT-MSG)
                   DELIMITED BY SIZE INTO AC-MSG
           END-IF.
       4700-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO S-REQUEST-ID
           STRING 'AD02' WS-NOW(3:14) WS-TASKN EIBTRMID
               DELIMITED BY SIZE INTO S-REQUEST-ID.
       5000-SEND.
           MOVE LOW-VALUES TO ADVM02AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-ACT TO ACTO
           MOVE WS-REP TO REPO
           MOVE WS-OTYP TO OTYPO
           MOVE WS-OID TO OIDO
           MOVE WS-BRANCH TO BRANCHO
           MOVE WS-TEAM TO TEAMO
           MOVE WS-TNAME TO TNAMEO
           MOVE WS-ADV TO ADVIDO
           MOVE WS-PCT TO PCTO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER PF5=SAVE PF3=ADVISOR INQUIRY' TO KEYSO
           EXEC CICS SEND MAP('ADVM02A') MAPSET('ADVM0200') ERASE
           END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
