      *================================================================*
      * CUSB3100 - EXCESS MARGIN CALCULATION                           *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * JOB JCUSEXMG STEP EM010. CUS-BR-011, PER MARGIN ACCOUNT:       *
      * EXCESS = MAX(0, MV LONG - 1.40 * DEBIT BALANCE).               *
      * MV LONG IS AV-MV-TD. DEBIT IS AV-MARGIN-DEBIT.                 *
      * ONLY 1.40 * DEBIT MAY BE HYPOTHECATED.                         *
      * ONE RECORD PER MARGIN ACCOUNT TO JCUSEXMG.EXCMRGN(+1),         *
      * FRAMED HD/TL. A MARGIN ACCOUNT WITH NO VALUATION FOR THE RUN   *
      * DATE IS REJECTED.                                              *
      * NOT ADDED TO THE DAILY STREAM.                                 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CUSB3100.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT ACCT-FILE ASSIGN TO ACCOUNT
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS ACF-KEY FILE STATUS IS WS-FS-AC.
           SELECT AVAL-FILE ASSIGN TO PRTAVAL
               ORGANIZATION IS INDEXED ACCESS MODE IS DYNAMIC
               RECORD KEY IS AVF-KEY FILE STATUS IS WS-FS-AV.
           SELECT OUT-FILE ASSIGN TO EXCMRGN
               ORGANIZATION IS SEQUENTIAL.
           SELECT REJECT-FILE ASSIGN TO REJECTS
               ORGANIZATION IS SEQUENTIAL.
           SELECT OPTIONAL AUDHIST-FILE ASSIGN TO AUDHIST
               ORGANIZATION IS SEQUENTIAL.
       DATA DIVISION.
       FILE SECTION.
       FD  ACCT-FILE.
       01  ACF-REC.
           05  ACF-KEY                  PIC X(10).
           05  FILLER                   PIC X(590).
       FD  AVAL-FILE.
       01  AVF-REC.
           05  AVF-KEY                  PIC X(18).
           05  FILLER                   PIC X(282).
       FD  OUT-FILE RECORDING MODE F.
       01  OUT-REC                      PIC X(120).
       FD  REJECT-FILE RECORDING MODE F.
       01  REJECT-REC                   PIC X(400).
       FD  AUDHIST-FILE RECORDING MODE F.
       COPY WCAUDHST.
       WORKING-STORAGE SECTION.
       COPY WCPGMWS.
       COPY CLICACCT.
       COPY PRTCAVAL.
       COPY CUSCEXMG.
       COPY WCTRDREC.
       01  WS-FS-AC                     PIC XX.
       01  WS-FS-AV                     PIC XX.
       01  WS-AC-EOF                    PIC X VALUE 'N'.
       01  WS-MARGIN                    PIC 9(7) VALUE 0.
       01  WS-MISSING                   PIC 9(7) VALUE 0.
       01  WS-PLEDGE                    PIC S9(13)V99 COMP-3.
       01  WS-EXCESS                    PIC S9(13)V99 COMP-3.
       01  WS-HASH                      PIC S9(15)V99 COMP-3 VALUE 0.
       01  WS-AV-EOF                    PIC X VALUE 'N'.
       01  WS-FOUND                     PIC X VALUE 'N'.
       01  WS-BEST-DATE                 PIC 9(8) VALUE 0.
       PROCEDURE DIVISION.
       0000-MAIN.
           MOVE 'CUSB3100' TO WS-PGM-ID
           PERFORM 9000-RUN-INIT
           OPEN INPUT ACCT-FILE AVAL-FILE
           OPEN OUTPUT OUT-FILE REJECT-FILE
           OPEN EXTEND AUDHIST-FILE
           PERFORM 3000-HEADER
           PERFORM UNTIL WS-AC-EOF = 'Y'
               READ ACCT-FILE NEXT INTO CLI-ACCOUNT-REC
                   AT END MOVE 'Y' TO WS-AC-EOF
               END-READ
               IF WS-AC-EOF NOT = 'Y'
                   IF AC-ACCT-TYPE = 'MG'
                       ADD 1 TO WS-READ-CNT
                       PERFORM 1000-ONE
                   END-IF
               END-IF
           END-PERFORM
           PERFORM 3100-TRAILER
           DISPLAY 'CUSB3100 MARGIN ACCOUNTS ' WS-MARGIN
                   ' NO VALUATION ' WS-MISSING
           CLOSE ACCT-FILE AVAL-FILE OUT-FILE REJECT-FILE
           CLOSE AUDHIST-FILE
           PERFORM 9800-RUN-TERM
           GOBACK.
       1000-ONE.
           PERFORM 2000-FIND-AVAL
           IF WS-FOUND NOT = 'Y'
               ADD 1 TO WS-MISSING
               MOVE 'NO VALUATION FOR MARGIN ACCOUNT'
                 TO ER-MESSAGE
               MOVE 'CUS-BR-011' TO ER-RULE-ID
               MOVE 4 TO ER-SEVERITY
               MOVE AC-ACCOUNT-NO TO ER-RECORD-KEY
               PERFORM 9200-WRITE-REJECT
               EXIT PARAGRAPH
           END-IF
           COMPUTE WS-PLEDGE = AV-MARGIN-DEBIT * 1.40
           COMPUTE WS-EXCESS = AV-MV-TD - WS-PLEDGE
           IF WS-EXCESS < 0
               MOVE 0 TO WS-EXCESS
           END-IF
           INITIALIZE CUS-EXMG-REC
           MOVE 'EM' TO EX-REC-TYPE
           MOVE AC-ACCOUNT-NO TO EX-ACCOUNT-NO
           MOVE RX-BUS-DATE TO EX-BUS-DATE
           MOVE AC-ACCT-TYPE TO EX-ACCT-TYPE
           MOVE AV-MV-TD TO EX-MV
           MOVE AV-MARGIN-DEBIT TO EX-DEBIT
           MOVE WS-PLEDGE TO EX-PLEDGE
           MOVE WS-EXCESS TO EX-EXCESS
           MOVE CUS-EXMG-REC TO OUT-REC
           WRITE OUT-REC
           ADD 1 TO WS-MARGIN
           ADD 1 TO WS-WRITE-CNT
           ADD WS-EXCESS TO WS-HASH.
       2000-FIND-AVAL.
           MOVE 'N' TO WS-FOUND
           MOVE 'N' TO WS-AV-EOF
           MOVE 0 TO WS-BEST-DATE
           MOVE LOW-VALUES TO AVF-KEY
           START AVAL-FILE KEY NOT < AVF-KEY
               INVALID KEY MOVE 'Y' TO WS-AV-EOF
           END-START
           PERFORM UNTIL WS-AV-EOF = 'Y'
               READ AVAL-FILE NEXT
                   AT END MOVE 'Y' TO WS-AV-EOF
               END-READ
               IF WS-AV-EOF NOT = 'Y'
                   MOVE AVF-REC TO PRT-ACCTVAL-REC
                   IF AV-ACCOUNT-NO = AC-ACCOUNT-NO
                      AND AV-VAL-DATE <= RX-BUS-DATE
                      AND AV-VAL-DATE >= WS-BEST-DATE
                       MOVE 'Y' TO WS-FOUND
                       MOVE AV-VAL-DATE TO WS-BEST-DATE
                   END-IF
               END-IF
           END-PERFORM
           IF WS-FOUND = 'Y'
               MOVE AC-ACCOUNT-NO TO AV-ACCOUNT-NO
               MOVE WS-BEST-DATE TO AV-VAL-DATE
               MOVE AV-KEY TO AVF-KEY
               READ AVAL-FILE INTO PRT-ACCTVAL-REC
                   INVALID KEY MOVE 'N' TO WS-FOUND
               END-READ
           END-IF.
       3000-HEADER.
           MOVE 'HDR ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'HD' TO FH-REC-TYPE
           MOVE 'EXCMRGN' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSEXMG' TO FH-PRODUCER-JOB
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC.
       3100-TRAILER.
           MOVE 'TRL ' TO FH-CTL-FUNCTION
           INITIALIZE WC-FILHDR-REC
           MOVE 'TL' TO FH-REC-TYPE
           MOVE 'EXCMRGN' TO FH-FILE-ID
           MOVE RX-BUS-DATE TO FH-BUS-DATE
           MOVE 'JCUSEXMG' TO FH-PRODUCER-JOB
           MOVE WS-MARGIN TO FH-REC-COUNT
           MOVE WS-HASH TO FH-HASH-TOTAL OF WC-FILHDR-REC
           CALL 'WCSU0030' USING FH-CTL WC-FILHDR-REC
           MOVE WC-FILHDR-REC TO OUT-REC
           WRITE OUT-REC.
       COPY WCPSTD.
