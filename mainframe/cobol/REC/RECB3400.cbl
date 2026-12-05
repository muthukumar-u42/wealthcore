      *================================================================*
      * RECB3400 - AUTO-RESOLVE BREAKS ON A LATER MATCH                *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * PARM = RECON ID. RUNS AFTER RECB1100 IN EVERY MATCHER JOB.     *
      * LOADS TODAY'S MATCHED ITEMS (MATCHES(+1)) AND RESOLVES (RS)    *
      * EVERY OPEN BREAK OF THE RECON WHOSE ITEM KEY                   *
      * '<PREFIX> <ITEM ID>' MATCHED TODAY. FIRST-SEEN DATE AND AGE ARE*
      * KEPT SO THE AGE HISTORY SURVIVES THE RESOLUTION (REC-BR-005).  *
      * A RESOLVED-BREAK LINE IS WRITTEN TO THE SPOOL FOR EACH ONE.    *
      * RULES : REC-BR-005                                             *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. RECB3400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT DEFN-FILE    ASSIGN TO RECDEFN
               ORGANIZATION IS INDEXED ACCESS MODE IS RANDOM
               RECORD KEY IS RDF-KEY FILE STATUS IS WS-FS-RD.
           SELECT MATCH-FILE   ASSIGN TO MATCHES
               ORGANIZATION IS SEQUENTIAL.
           SELECT BRK-FILE     ASSIGN TO RECBRK
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS BKF-KEY FILE STATUS IS WS-FS-BK.
           SELECT REJECT-FILE  ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  DEFN-FILE.
       01  RDF-REC.
           05  RDF-KEY                  PIC X(8).
           05  FILLER                   PIC X(192).
       FD  MATCH-FILE RECORDING MODE F.
       01  MATCH-IN                     PIC X(120).
       FD  BRK-FILE.
       01  BKF-REC.
           05  BKF-KEY                  PIC X(16).
           05  FILLER                   PIC X(234).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       01  WS-FS-RD                     PIC X(2).
       01  WS-FS-BK                     PIC X(2).
       01  WS-RECON                     PIC X(8).
       01  WS-SCAN-END                  PIC X(1).
       01  WS-M-N                       PIC S9(4) COMP VALUE 0.
       01  WS-M-TAB.
           05  WS-M-KEY                 PIC X(40) OCCURS 4000.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-RES-CNT                   PIC 9(7) VALUE 0.
       01  WS-OPEN-CNT                  PIC 9(7) VALUE 0.
       01  WS-E-M                       PIC 9(7).
       COPY RECCDEFN.
       COPY RECCMTCH.
       COPY RECCBRK.
       COPY WCTRDREC.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'RECB3400' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           MOVE RX-PARM(1:8) TO WS-RECON
           OPEN INPUT DEFN-FILE MATCH-FILE
           OPEN I-O BRK-FILE
           OPEN OUTPUT REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           IF WS-FS-RD NOT = '00' OR WS-FS-BK NOT = '00'
               MOVE 'U0101' TO RX-ABEND-CODE
               MOVE 'OPEN FAILED ON RECDEFN OR RECBRK'
                 TO RX-ABEND-REASON
               PERFORM 9900-ABEND
           END-IF
           MOVE WS-RECON TO RDF-KEY
           READ DEFN-FILE INTO REC-DEFN-REC
               INVALID KEY
                   MOVE 'U0102' TO RX-ABEND-CODE
                   MOVE 'RECON DEFINITION NOT FOUND (PARM)'
                     TO RX-ABEND-REASON
                   PERFORM 9900-ABEND
           END-READ
           PERFORM 1000-LOAD-MATCHES
           PERFORM 2000-RESOLVE
           MOVE WS-M-N TO WS-E-M
           DISPLAY 'RECB3400 ' WS-RECON ' MATCHED ITEMS ' WS-E-M
                   ' OPEN BREAKS ' WS-OPEN-CNT ' RESOLVED ' WS-RES-CNT
           MOVE WS-RES-CNT TO WS-CTL-COUNT
           CLOSE DEFN-FILE MATCH-FILE BRK-FILE REJECT-FILE
                 AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
      *----------------------------------------------------------------*
       1000-LOAD-MATCHES.
           MOVE 'N' TO WS-EOF
           PERFORM UNTIL WS-EOF = 'Y'
               READ MATCH-FILE INTO REC-MATCH-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N' AND MT-RECON-ID = WS-RECON
                   ADD 1 TO WS-READ-CNT
                   IF WS-M-N < 4000
                       ADD 1 TO WS-M-N
                       MOVE SPACES TO WS-M-KEY(WS-M-N)
                       STRING RD-BRK-PREFIX DELIMITED BY SPACE
                           ' ' MT-ITEM-ID
                           DELIMITED BY SIZE INTO WS-M-KEY(WS-M-N)
                   ELSE
                       MOVE 'REC-BR-005' TO ER-RULE-ID
                       MOVE 4 TO ER-SEVERITY
                       MOVE MT-ITEM-ID TO ER-RECORD-KEY
                       MOVE 'MATCH TABLE FULL - ITEM NOT CHECKED'
                         TO ER-MESSAGE
                       PERFORM 9200-WRITE-REJECT
                   END-IF
               END-IF
           END-PERFORM.
      *> RULE REC-BR-005 ITEMS MATCHED IN A LATER RUN AUTO-RESOLVE THE
      *> OPEN BREAK, KEEPING ITS AGE HISTORY
       2000-RESOLVE.
           MOVE 'N' TO WS-SCAN-END
           MOVE LOW-VALUES TO BKF-KEY
           START BRK-FILE KEY IS NOT LESS THAN BKF-KEY
               INVALID KEY MOVE 'Y' TO WS-SCAN-END
           END-START
           PERFORM UNTIL WS-SCAN-END = 'Y'
               READ BRK-FILE NEXT RECORD INTO REC-BREAK-REC
                   AT END MOVE 'Y' TO WS-SCAN-END
               END-READ
               IF WS-SCAN-END = 'N' AND BK-RECON-ID = WS-RECON
                  AND BK-STATUS NOT = 'RS' AND BK-STATUS NOT = 'CL'
                   ADD 1 TO WS-OPEN-CNT
                   PERFORM VARYING WS-K FROM 1 BY 1
                           UNTIL WS-K > WS-M-N
                              OR WS-M-KEY(WS-K) = BK-ITEM-KEY
                       CONTINUE
                   END-PERFORM
                   IF WS-K <= WS-M-N
                       MOVE 'RS' TO BK-STATUS
                       MOVE 0 TO BK-DIFF
                       MOVE RX-RUN-ID TO BK-RUN-ID
                       REWRITE BKF-REC FROM REC-BREAK-REC
                       ADD 1 TO WS-RES-CNT WS-WRITE-CNT
                       DISPLAY 'RECB3400 ' WS-RECON ' BREAK '
                               BK-BREAK-ID ' RESOLVED ' BK-CATEGORY
                               ' ' BK-ITEM-KEY ' AGE ' BK-AGE-BD
                   END-IF
               END-IF
           END-PERFORM.
       COPY WCPSTD.
