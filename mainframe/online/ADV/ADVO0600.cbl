      *================================================================*
      * ADVO0600 - PAYOUT STATEMENT AD06 (MAP ADVM06A)                 *
      * TYPE AN ADVISOR ID AND A PERIOD YYYYMM.                        *
      * READS WCL.ADV.PAYOUT.KSDS, THE BATCH PAYOUT MASTER.            *
      * ADV-BR-061. PF3 RETURNS TO ADVISOR INQUIRY ADVO0100.           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. ADVO0600.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PAY-FILE ASSIGN TO ADVPAYO
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS PYF-KEY FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  PAY-FILE.
       01  PYF-REC.
           05  PYF-KEY                  PIC X(14).
           05  FILLER                   PIC X(186).
       WORKING-STORAGE SECTION.
       COPY ADVCOMM.
       COPY ADVM0600.
       COPY ADVCPAYO.
       01  WS-RESP                      PIC S9(8) COMP.
       01  WS-USERID                    PIC X(8).
       01  WS-FS                        PIC XX.
       01  WS-WORK                      PIC X(120).
       01  WS-PATH                      PIC X(160).
       01  WS-ADV                       PIC X(8) VALUE SPACES.
       01  WS-PERIOD                    PIC X(6) VALUE SPACES.
       01  WS-FOUND                     PIC X(1).
       01  WS-E-AMT                     PIC -(11)9.99.
       01  WS-E-RATE                    PIC 9.9(4).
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
           IF AC-FROM-PGM NOT = 'ADVO0600'
               MOVE 'TYPE AN ADVISOR ID AND PERIOD' TO AC-MSG
               PERFORM 5000-SEND
           ELSE
               MOVE AC-ADVISOR TO WS-ADV
               PERFORM 2000-PROCESS-KEY
           END-IF
           MOVE 'ADVO0600' TO AC-FROM-PGM
           EXEC CICS RETURN TRANSID('AD06')
                COMMAREA(ADV-COMMAREA) LENGTH(LENGTH OF ADV-COMMAREA)
           END-EXEC.
       2000-PROCESS-KEY.
           EVALUATE EIBAID
             WHEN DFHPF3
               MOVE 'ADVO0600' TO AC-FROM-PGM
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
           EXEC CICS RECEIVE MAP('ADVM06A') MAPSET('ADVM0600')
                RESP(WS-RESP) END-EXEC
           IF WS-RESP NOT = 0
               EXIT PARAGRAPH
           END-IF
           INSPECT ADVIDI REPLACING ALL LOW-VALUES BY SPACES
           INSPECT PERIODI REPLACING ALL LOW-VALUES BY SPACES
           IF FUNCTION TRIM(ADVIDI) NOT = SPACES
               MOVE FUNCTION UPPER-CASE(ADVIDI) TO WS-ADV
           END-IF
           IF FUNCTION TRIM(PERIODI) NOT = SPACES
               MOVE PERIODI TO WS-PERIOD
           END-IF
           MOVE WS-ADV TO AC-ADVISOR.
       3000-INQUIRE.
           INITIALIZE ADV-PAYOUT-REC
           MOVE 'N' TO WS-FOUND
           IF WS-ADV = SPACES OR WS-PERIOD = SPACES
               MOVE 'TYPE AN ADVISOR ID AND PERIOD' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           IF WS-PERIOD IS NOT NUMERIC
               MOVE 'PERIOD MUST BE YYYYMM' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           PERFORM 3100-OPEN
           IF WS-FS NOT = '00'
               MOVE 'PAYOUT FILE NOT AVAILABLE' TO AC-MSG
               EXIT PARAGRAPH
           END-IF
           MOVE WS-ADV TO PO-ADVISOR-ID
           MOVE WS-PERIOD TO PO-PERIOD
           MOVE PO-KEY TO PYF-KEY
           READ PAY-FILE INTO ADV-PAYOUT-REC
               INVALID KEY MOVE 'N' TO WS-FOUND
               NOT INVALID KEY MOVE 'Y' TO WS-FOUND
           END-READ
           CLOSE PAY-FILE
           IF WS-FOUND = 'Y'
               MOVE 'STATEMENT FOUND' TO AC-MSG
           ELSE
               MOVE 'NO PAYOUT STATEMENT' TO AC-MSG
               INITIALIZE ADV-PAYOUT-REC
           END-IF.
       3100-OPEN.
           DISPLAY 'WC_WORK' UPON ENVIRONMENT-NAME
           ACCEPT WS-WORK FROM ENVIRONMENT-VALUE
           IF WS-WORK = SPACES
               MOVE 'work' TO WS-WORK
           END-IF
           MOVE SPACES TO WS-PATH
           STRING FUNCTION TRIM(WS-WORK)
                  '/data/WCL.ADV.PAYOUT.KSDS'
               DELIMITED BY SIZE INTO WS-PATH
           SET ENVIRONMENT 'DD_ADVPAYO' TO WS-PATH
           OPEN INPUT PAY-FILE.
       5000-SEND.
           MOVE LOW-VALUES TO ADVM06AO
           MOVE WS-USERID TO USERIDO
           MOVE WS-ADV TO ADVIDO
           MOVE WS-PERIOD TO PERIODO
           MOVE PO-PROD-COMM TO WS-E-AMT
           MOVE WS-E-AMT TO CPRODO
           MOVE PO-PROD-CLAW TO WS-E-AMT
           MOVE WS-E-AMT TO CLAWPO
           MOVE PO-GROSS TO WS-E-AMT
           MOVE WS-E-AMT TO GROSSO
           MOVE PO-DEFERRED TO WS-E-AMT
           MOVE WS-E-AMT TO DEFERO
           MOVE PO-CLAW-PAYOUT TO WS-E-AMT
           MOVE WS-E-AMT TO CLAWO
           MOVE PO-NET TO WS-E-AMT
           MOVE WS-E-AMT TO NETO
           MOVE PO-RATE-START TO WS-E-RATE
           MOVE WS-E-RATE TO RATEO
           MOVE PO-STATUS TO STATO
           MOVE AC-MSG TO MSGO
           MOVE SPACES TO AC-MSG
           MOVE 'ENTER=INQUIRE PF3=ADVISOR INQUIRY' TO KEYSO
           EXEC CICS SEND MAP('ADVM06A') MAPSET('ADVM0600') ERASE
           END-EXEC.
       9999-END-OF-PROGRAM.
           GOBACK.
