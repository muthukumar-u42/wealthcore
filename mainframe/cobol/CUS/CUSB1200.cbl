      *================================================================*
      * CUSB1200 - STOCK RECORD BALANCE PROOF                          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSSTKR STEP SK010. CUS-BR-001, PER SECURITY:             *
      * OWNERSHIP = SUM OF SETTLED LONG QUANTITIES PLUS THE ABSOLUTE   *
      * VALUE OF SHORT QUANTITIES, ALL ACCOUNTS INCLUDING HOUSE.       *
      * LOCATED = SUM OF LOCATION QUANTITIES.                          *
      * DIFFERENCE = OWNERSHIP - LOCATED. ZERO IS BALANCED.            *
      * A DIFFERENCE IS A STOCK-RECORD BREAK, RESULT BREAK, RC 4.      *
      * ONE RECORD PER SECURITY TO JCUSSTKR.STKPROOF(+1), FRAMED HD/TL.*
      * NOT ADDED TO THE DAILY STREAM, SO THE GOLDEN OUTPUT IS SAME.   *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB1200.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT POS-FILE ASSIGN TO POSMAST
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS PMF-KEY FILE STATUS IS WS-FS-PM.
           SELECT LOC-FILE ASSIGN TO CUSLOCN
               ORGANIZATION IS INDEXED ACCESS MODE IS SEQUENTIAL
               RECORD KEY IS LCF-KEY FILE STATUS IS WS-FS-LC.
           SELECT OUT-FILE ASSIGN TO STKPROOF
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  POS-FILE.
       01  PMF-REC.
           05  PMF-KEY                  PIC X(22).
           05  FILLER                   PIC X(178).
       FD  LOC-FILE.
       01  LCF-REC.
           05  LCF-KEY                  PIC X(26).
           05  FILLER                   PIC X(94).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY POSCPOSM.
       COPY CUSCLOCN.
       COPY CUSCSTKP.
       COPY WCTRDREC.
       01  WS-FS-PM                     PIC XX.
       01  WS-FS-LC                     PIC XX.
       01  WS-PM-EOF                    PIC X VALUE 'N'.
       01  WS-LC-EOF                    PIC X VALUE 'N'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-KEYSEC                    PIC X(12).
       01  WS-OWN                       PIC S9(13)V9(4) COMP-3.
       01  WS-SHORT                     PIC S9(13)V9(4) COMP-3.
       01  WS-DIFF                      PIC S9(15)V9(4) COMP-3.
       01  WS-BRK                       PIC 9(7) VALUE 0.
       01  WS-BAL                       PIC 9(7) VALUE 0.
       01  WS-HASH                      PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-SEC-N                     PIC S9(4) COMP VALUE 0.
       01  WS-SEC-TAB.
           05  WS-SEC-ENT OCCURS 500 TIMES.
               10  WS-ST-SEC            PIC X(12).
               10  WS-ST-OWN            PIC S9(15)V9(4) COMP-3.
               10  WS-ST-LOC            PIC S9(15)V9(4) COMP-3.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB1200' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT POS-FILE LOC-FILE
           OPEN OUTPUT OUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-PM NOT = '00' OR WS-FS-LC NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON POSMAST/LOCATION' TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           PERFORM 1000-LOAD-POS
           PERFORM 2000-LOAD-LOC
           PERFORM 3000-WRITE
           CLOSE POS-FILE LOC-FILE OUT-FILE REJECT-FILE AUDHIST-FILE
           IF WS-BRK > 0
               MOVE 4 TO WS-MAX-SEV
           END-IF
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-LOAD-POS.
           PERFORM UNTIL WS-PM-EOF = 'Y'
               READ POS-FILE INTO POS-POSITION-REC
                   AT END MOVE 'Y' TO WS-PM-EOF
               END-READ
               IF WS-PM-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   MOVE 0 TO WS-OWN
                   IF PM-SD-QTY > 0
                       MOVE PM-SD-QTY TO WS-OWN
                   END-IF
                   COMPUTE WS-SHORT = FUNCTION ABS(PM-SHORT-QTY)
                   ADD WS-SHORT TO WS-OWN
                   MOVE PM-SECURITY-ID TO WS-KEYSEC
                   PERFORM 4000-FIND
                   ADD WS-OWN TO WS-ST-OWN(WS-I)
               END-IF
           END-PERFORM.
       2000-LOAD-LOC.
           PERFORM UNTIL WS-LC-EOF = 'Y'
               READ LOC-FILE INTO CUS-LOCATION-REC
                   AT END MOVE 'Y' TO WS-LC-EOF
               END-READ
               IF WS-LC-EOF NOT = 'Y'
                   ADD 1 TO WS-READ-CNT
                   MOVE CL-SECURITY-ID TO WS-KEYSEC
                   PERFORM 4000-FIND
                   ADD CL-QTY TO WS-ST-LOC(WS-I)
               END-IF
           END-PERFORM.
       4000-FIND.
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > WS-SEC-N
                      OR WS-ST-SEC(WS-I) = WS-KEYSEC
               CONTINUE
           END-PERFORM
           IF WS-I > WS-SEC-N
               IF WS-SEC-N >= 500
                   MOVE 'U0102' TO RX-ABEND-CODE
                   MOVE 'SECURITY TABLE FULL (500)' TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
               END-IF
               ADD 1 TO WS-SEC-N
               MOVE WS-SEC-N TO WS-I
               IF WS-I NOT = 1
                   MOVE WS-KEYSEC TO WS-ST-SEC(WS-I)
               END-IF
               MOVE 0 TO WS-ST-OWN(WS-I)
               MOVE 0 TO WS-ST-LOC(WS-I)
           END-IF.
       3000-WRITE.
           MOVE 'HDR ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'HD' TO FH-REC-TYPE
           MOVE 'STKPROOF' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSSTKR' TO FH-PRODUCER-JOB
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-SEC-N
               IF WS-ST-OWN(WS-I) = 0 AND WS-ST-LOC(WS-I) = 0
                   CONTINUE
               ELSE
                   PERFORM 3100-ONE
               END-IF
           END-PERFORM
           MOVE 'TRL ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'TL' TO FH-REC-TYPE
           MOVE 'STKPROOF' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSSTKR' TO FH-PRODUCER-JOB
           COMPUTE FH-REC-COUNT = WS-BAL + WS-BRK
           MOVE WS-HASH TO FH-HASH-TOTAL OF WC-FILHDR-REC
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC
           DISPLAY 'CUSB1200 SECURITIES ' WS-SEC-N
                   ' BALANCED ' WS-BAL ' BREAKS ' WS-BRK.
       3100-ONE.
           INITIALIZE CUS-STKPROOF-REC
           MOVE 'SR' TO SR-REC-TYPE
           MOVE WS-ST-SEC(WS-I) TO SR-SECURITY-ID
           MOVE WS-ST-OWN(WS-I) TO SR-OWNERSHIP
           MOVE WS-ST-LOC(WS-I) TO SR-LOCATED
           COMPUTE WS-DIFF = WS-ST-OWN(WS-I) - WS-ST-LOC(WS-I)
           MOVE WS-DIFF TO SR-DIFFERENCE
           MOVE RX-BUS-DATE TO SR-BUS-DATE
           IF WS-DIFF = 0
               MOVE 'BALANCED' TO SR-RESULT
               ADD 1 TO WS-BAL
           ELSE
               MOVE 'BREAK' TO SR-RESULT
               ADD 1 TO WS-BRK
           END-IF
           ADD SR-OWNERSHIP TO WS-HASH
           MOVE CUS-STKPROOF-REC TO OUT-REC
           WRITE OUT-REC
           ADD 1 TO WS-WRITE-CNT.
       COPY WCPSTD.
