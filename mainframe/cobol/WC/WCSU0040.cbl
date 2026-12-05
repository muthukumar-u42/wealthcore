      *================================================================*
      * PROGRAM : WCSU0040                                             *
      * TITLE   : NEXT-SEQUENCE SERVICE (KSDS WCx.WC.SEQCTL.KSDS)       *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SEQUENCES ARE <APP>_SEQ_<ENTITY> ON DB2 (04 SECTION 5). FOR    *
      * BATCH THE COUNTER LIVES IN A SHARED KSDS SO VSAM-ONLY JOBS CAN  *
      * ALLOCATE IDS. RESET RULE 'D' RESTARTS THE COUNTER AT 1 EACH     *
      * BUSINESS DAY (JOURNAL IDS, MOVEMENT IDS); 'N' NEVER RESETS.     *
      * RULES: GLX-BR-012 (JOURNAL ID SEQ), CTR TRADE ID SEQUENCES       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCSU0040.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT SEQCTL-FILE ASSIGN TO SEQCTL
               ORGANIZATION IS INDEXED
               ACCESS MODE IS RANDOM
               RECORD KEY IS SQF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  SEQCTL-FILE.
       01  SEQCTL-FREC.
           05  SQF-KEY                  PIC X(11).
           05  FILLER                   PIC X(69).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       COPY WCSEQCTL.
       LINKAGE SECTION.
       COPY WCSEQLNK.
       PROCEDURE DIVISION USING WC-SEQ-PARMS.
       0000-MAIN.
           MOVE '00' TO SQP-RESULT
           IF WS-OPEN = 'N'
               OPEN I-O SEQCTL-FILE
               IF WS-FS = '35'
                   OPEN OUTPUT SEQCTL-FILE
                   CLOSE SEQCTL-FILE
                   OPEN I-O SEQCTL-FILE
               END-IF
               MOVE 'Y' TO WS-OPEN
           END-IF
           MOVE SQP-APP  TO SQ-APP
           MOVE SQP-NAME TO SQ-NAME
           MOVE SQ-KEY   TO SQF-KEY
           READ SEQCTL-FILE INTO WC-SEQCTL-REC
               INVALID KEY
                   INITIALIZE WC-SEQCTL-REC
                   MOVE SQP-APP  TO SQ-APP
                   MOVE SQP-NAME TO SQ-NAME
                   MOVE 1        TO SQ-NEXT
                   MOVE 'N'      TO SQ-RESET-RULE
                   MOVE SQP-BUS-DATE TO SQ-LAST-DATE
                   MOVE WC-SEQCTL-REC TO SEQCTL-FREC
                   WRITE SEQCTL-FREC
           END-READ
           IF SQ-RESET-RULE = 'D' AND SQ-LAST-DATE NOT = SQP-BUS-DATE
               MOVE 1 TO SQ-NEXT
           END-IF
           MOVE SQ-NEXT      TO SQP-VALUE
           ADD 1             TO SQ-NEXT
           MOVE SQP-BUS-DATE TO SQ-LAST-DATE
           MOVE WC-SEQCTL-REC TO SEQCTL-FREC
           REWRITE SEQCTL-FREC
               INVALID KEY MOVE '91' TO SQP-RESULT
           END-REWRITE
           GOBACK.
