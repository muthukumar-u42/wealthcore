      *================================================================*
      * ADVO0500 - PRODUCTION INQUIRY AD05 (MAP ADVM05A)               *
      * TYPE AN ADVISOR ID AND, OPTIONALLY, A PERIOD YYYYMM.           *
      * SHOWS PRODUCTION CREDIT ROWS FROM WCL.ADV.PROD.KSDS AND THE    *
      * TOTAL CREDIT. UP TO 8 ROWS ARE SHOWN.                          *
      * PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.                       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0500.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PROD-FILE ASSIGN TO ADVPROD
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PRF-KEY FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  PROD-FILE.
       01  PRF-REC.
           05  PRF-KEY                  PIC X(35).
           05  FILLER                   PIC X(120).
       WORKING-STORAGE SECTION.
       COPY ADVCOMM.
       COPY ADVM0500.
       COPY ADVCPROD.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-FS                        PIC XX.
       01  WS-WORK                      PIC X(120).
       01  WS-PATH                      PIC X(160).
       01  WS-ADV                       PIC X(8) VALUE SPACES.
       01  WS-PERIOD                    PIC X(6) VALUE SPACES.
       01  WS-EOF                       PIC X(1) VALUE 'N'.
       01  WS-N                         PIC 9(3) VALUE 0.
       01  WS-SHOWN                     PIC 9(3) VALUE 0.
       01  WS-TOTAL                     PIC S9(11)V99 COMP-3 VALUE 0.
       01  WS-E-AMT                     PIC -(11)9.99.
       01  WS-E-CNT                     PIC Z(5)9.
       01  WS-LINE                      PIC X(76).
       01  WS-IDX                       PIC 9(1).
       01  WS-LINES.
           05  WS-LINE-ROW              PIC X(76) OCCURS 8.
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
           IF AC-FROM-PGM NOT = 'ADVO0500'
               MOVE 'TYPE AN ADVISOR ID' TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               MOVE AC-ADVISOR TO WS-ADV
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0500' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD05')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0500' TO AC-FROM-PGM
               EXEC CICS XCTL PROGRAM('ADVO0100')
                    COMMAREA(ADV-COMMAREA)
                    LENGTH(LENGTH OF ADV-COMMAREA) END-EXEC
             WHEN DFHENTER
               PERFORM 2100-RECEIVE
               PERFORM 3000-INQUIRE
               PERFORM 5000-SEND
             WHEN OTHER
               MOVE 'INVALID KEY - ENTER OR PF3' TO AC-MSG
               PERFORM 5000-SEND
           END-EVALUATE.
       2100-RECEIVE.
           EXEC CICS RECEIVE MAP('ADVM05A') MAPSET('ADVM0500')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           INSPECT ADVIDI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT PERIODI REPLACING ALL LOW-VALUES BY SPACES
           IF FUNCTION TRIM(ADVIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ADVIDI) TO WS-ADV
           END-IF
           MOVE WS-ADV TO AC-ADVISOR
           MOVE PERIODI TO WS-PERIOD.
       3000-INQUIRE.
           MOVE 0 TO WS-N WS-SHOWN WS-TOTAL
           PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 8
               MOVE SPACES TO WS-LINE-ROW(WS-IDX)
           END-PERFORM
           IF WS-ADV = SPACES
               MOVE 'TYPE AN ADVISOR ID' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-OPEN
           IF WS-FS NOT = '00'
               MOVE 'PRODUCTION FILE NOT AVAILABLE' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ PROD-FILE NEXT RECORD INTO ADV-PROD-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF NOT = 'Y'
                   PERFORM 3200-ONE-ROW
               END-IF
           END-PERFORM
           CLOSE PROD-FILE
           IF WS-N = 0
               MOVE 'NO PRODUCTION FOR ADVISOR' TO AC-MSG
           ELSE
               MOVE 'PRODUCTION FOUND' TO AC-MSG
           END-IF.
       3100-OPEN.
           DISPLAY 'WC_WORK' UPON ENVIRONMENT-NAME
           ACCEPT WS-WORK FROM ENVIRONMENT-VALUE
           IF WS-WORK = SPACES
               MOVE 'work' TO WS-WORK
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM(WS-WORK)
                  '/data/WCL.ADV.PROD.KSDS'
               DELIMITED BY SIZE INTO WS-PATH
           SET ENVIRONMENT 'DD_ADVPROD' TO WS-PATH
           OPEN INPUT PROD-FILE.
       3200-ONE-ROW.
           IF PD-ADVISOR-ID NOT = WS-ADV
               EXIT PARAGRAPH
           END-IF
           IF FUNCTION TRIM(WS-PERIOD) NOT = SPACES
               IF PD-PERIOD NOT = FUNCTION NUMVAL(WS-PERIOD)
                   EXIT PARAGRAPH
               END-IF
           END-IF
           ADD 1 TO WS-N
           ADD PD-CREDIT TO WS-TOTAL
           IF WS-SHOWN < 8
               ADD 1 TO WS-SHOWN
               MOVE PD-CREDIT TO WS-E-AMT
               MOVE SPACES TO WS-LINE
               STRING PD-PERIOD ' '
                      PD-TRADE-ID ' '
                      PD-LEG-NO '   '
                      PD-SOURCE ' '
                      WS-E-AMT
                   DELIMITED BY SIZE INTO WS-LINE
               MOVE WS-LINE TO WS-LINE-ROW(WS-SHOWN)
           END-IF.
       5000-SEND.
           MOVE LOW-VALUES TO ADVM05AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-ADV TO ADVIDO
           MOVE WS-PERIOD TO PERIODO
           MOVE WS-LINE-ROW(1) TO L1O
           MOVE WS-LINE-ROW(2) TO L2O
           MOVE WS-LINE-ROW(3) TO L3O
           MOVE WS-LINE-ROW(4) TO L4O
           MOVE WS-LINE-ROW(5) TO L5O
           MOVE WS-LINE-ROW(6) TO L6O
           MOVE WS-LINE-ROW(7) TO L7O
           MOVE WS-LINE-ROW(8) TO L8O
           MOVE WS-TOTAL TO WS-E-AMT
           MOVE WS-E-AMT TO TOTALO
           MOVE WS-N TO WS-E-CNT
           MOVE WS-E-CNT TO ROWSO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER=INQUIRE PF3=ADVISOR INQUIRY' TO KEYSO
           EXEC CICS SEND MAP('ADVM05A') MAPSET('ADVM0500') ERASE
           END-EXEC.
       9999-END-OF-PROGRAM.
           GOBACK.
