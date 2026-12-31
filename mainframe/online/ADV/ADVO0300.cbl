      *================================================================*
      * ADVO0300 - SPLIT AGREEMENT MAINTENANCE AD03 (MAP ADVM03A)      *
      * PF5 CALLS ADVSP004. ADV-BR-002: 2 TO 4 LEGS SUMMING TO         *
      * 100.0000, EXACTLY ONE PRIMARY, APPROVED BY EVERY LEG ADVISOR   *
      * AND THE BRANCH MANAGER. ADV-BR-003: RETROACTIVE SPLIT NEEDS    *
      * COMPLIANCE AND FINANCE.                                        *
      * PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0300.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       COPY ADVCOMM.
       COPY ADVM0300.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-TASKN                     PIC 9(7).
       01  WS-NOW                       PIC X(21).
       01  WS-AGR                       PIC X(12).
       01  WS-REP                       PIC X(8).
       01  WS-FROM                      PIC X(8).
       01  WS-TO                        PIC X(8).
       01  WS-BDATE                     PIC X(8).
       01  WS-LEGS                      PIC X(120).
       01  WS-APPR                      PIC X(80).
       01  WS-BMGR                      PIC X(1).
       01  WS-COMP                      PIC X(1).
       01  WS-FIN                       PIC X(1).
       01  S-REQUEST-ID                 PIC X(36).
       01  S-AGREEMENT-ID               PIC X(12).
       01  S-REP-CODE                   PIC X(8).
       01  S-EFF-FROM                   PIC X(8).
       01  S-EFF-TO                     PIC X(8).
       01  S-BUS-DATE                   PIC X(8).
       01  S-LEGS                       PIC X(120).
       01  S-APPROVED                   PIC X(80).
       01  S-BRANCH-MGR                 PIC X(1).
       01  S-COMPLIANCE                 PIC X(1).
       01  S-FINANCE                    PIC X(1).
       01  S-USER                       PIC X(8).
       01  S-AGREEMENT-OUT              PIC X(12).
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
           IF AC-FROM-PGM NOT = 'ADVO0300'
               MOVE 'ENTER SPLIT AGREEMENT AND PRESS PF5'
                 TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               PERFORM 1900-RESTORE
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0300' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD03')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       1900-RESTORE.
           MOVE AC-AGR TO WS-AGR
           MOVE AC-REP TO WS-REP
           MOVE AC-FROM TO WS-FROM
           MOVE AC-TO TO WS-TO
           MOVE AC-BDATE TO WS-BDATE
           MOVE AC-LEGS TO WS-LEGS
           MOVE AC-APPR TO WS-APPR
           MOVE AC-BMGR TO WS-BMGR
           MOVE AC-COMP TO WS-COMP
           MOVE AC-FIN TO WS-FIN.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0300' TO AC-FROM-PGM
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
           EXEC CICS RECEIVE MAP('ADVM03A') MAPSET('ADVM0300')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           INSPECT AGRI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT REPI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT EFROMI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT ETOI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT BDATEI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT LEGSI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT APPRI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT BMGRI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT COMPI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT FINI REPLACING ALL LOW-VALUES BY SPACES
           IF AGRL > 0 AND FUNCTION TRIM(AGRI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(AGRI) TO WS-AGR
           END-IF
           IF REPL > 0 AND FUNCTION TRIM(REPI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(REPI) TO WS-REP
           END-IF
           IF EFROML > 0 AND FUNCTION TRIM(EFROMI) NOT = SPACES
               MOVE EFROMI TO WS-FROM
           END-IF
           IF ETOL > 0 AND FUNCTION TRIM(ETOI) NOT = SPACES
               MOVE ETOI TO WS-TO
           END-IF
           IF BDATEL > 0 AND FUNCTION TRIM(BDATEI) NOT = SPACES
               MOVE BDATEI TO WS-BDATE
           END-IF
           IF LEGSL > 0 AND FUNCTION TRIM(LEGSI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(LEGSI) TO WS-LEGS
           END-IF
           IF APPRL > 0 AND FUNCTION TRIM(APPRI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(APPRI) TO WS-APPR
           END-IF
           IF BMGRL > 0 AND FUNCTION TRIM(BMGRI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(BMGRI) TO WS-BMGR
           END-IF
           IF COMPL > 0 AND FUNCTION TRIM(COMPI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(COMPI) TO WS-COMP
           END-IF
           IF FINL > 0 AND FUNCTION TRIM(FINI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(FINI) TO WS-FIN
           END-IF.
       4000-SAVE.
           PERFORM 4700-REQUEST-ID
           MOVE WS-AGR TO S-AGREEMENT-ID
           MOVE WS-REP TO S-REP-CODE
           MOVE WS-FROM TO S-EFF-FROM
           MOVE WS-TO TO S-EFF-TO
           MOVE WS-BDATE TO S-BUS-DATE
           MOVE WS-LEGS TO S-LEGS
           MOVE WS-APPR TO S-APPROVED
           MOVE WS-BMGR TO S-BRANCH-MGR
           MOVE WS-COMP TO S-COMPLIANCE
           MOVE WS-FIN TO S-FINANCE
           MOVE WS-USERID TO S-USER
           MOVE SPACES TO S-AGREEMENT-OUT S-STATUS
                          S-RESULT-CODE S-RESULT-MSG
           CALL 'ADVSP004' USING S-REQUEST-ID S-AGREEMENT-ID
                S-REP-CODE S-EFF-FROM S-EFF-TO S-BUS-DATE S-LEGS
                S-APPROVED S-BRANCH-MGR S-COMPLIANCE S-FINANCE
                S-USER S-AGREEMENT-OUT S-STATUS
                S-RESULT-CODE S-RESULT-MSG
           END-CALL
           IF S-RESULT-CODE = '0000'
               STRING 'ADVSP004: ' FUNCTION TRIM(S-RESULT-MSG)
                   DELIMITED BY SIZE INTO AC-MSG
           ELSE
               STRING 'ADVSP004 ' S-RESULT-CODE ': '
                      FUNCTION TRIM(S-RESULT-MSG)
                   DELIMITED BY SIZE INTO AC-MSG
           END-IF.
       4700-REQUEST-ID.
           MOVE EIBTASKN TO WS-TASKN
           MOVE FUNCTION CURRENT-DATE TO WS-NOW
           MOVE SPACES TO S-REQUEST-ID
           STRING 'AD03' WS-NOW(3:14) WS-TASKN EIBTRMID
               DELIMITED BY SIZE INTO S-REQUEST-ID.
       5000-SEND.
           MOVE WS-AGR TO AC-AGR
           MOVE WS-REP TO AC-REP
           MOVE WS-FROM TO AC-FROM
           MOVE WS-TO TO AC-TO
           MOVE WS-BDATE TO AC-BDATE
           MOVE WS-LEGS TO AC-LEGS
           MOVE WS-APPR TO AC-APPR
           MOVE WS-BMGR TO AC-BMGR
           MOVE WS-COMP TO AC-COMP
           MOVE WS-FIN TO AC-FIN
           MOVE LOW-VALUES TO ADVM03AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-AGR TO AGRO
           MOVE WS-REP TO REPO
           MOVE WS-FROM TO EFROMO
           MOVE WS-TO TO ETOO
           MOVE WS-BDATE TO BDATEO
           MOVE WS-LEGS TO LEGSO
           MOVE WS-APPR TO APPRO
           MOVE WS-BMGR TO BMGRO
           MOVE WS-COMP TO COMPO
           MOVE WS-FIN TO FINO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER PF5=SAVE PF3=ADVISOR INQUIRY' TO KEYSO
           EXEC CICS SEND MAP('ADVM03A') MAPSET('ADVM0300') ERASE
           END-EXEC.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK AFTER THE LAST LINE
      *> OF THE PROGRAM; KEEP THIS EMPTY PARAGRAPH LAST.
       9999-END-OF-PROGRAM.
           GOBACK.
