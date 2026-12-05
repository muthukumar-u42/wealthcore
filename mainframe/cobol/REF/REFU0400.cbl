      *================================================================*
      * PROGRAM : REFU0400                                             *
      * TITLE   : EFFECTIVE-DATED PARAMETER READ (REF_REG_PARAM)        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * KSDS WCx.REF.PARMS.KSDS (DD REFPARM). KEY PARAM-ID + EFF-FROM.  *
      * RETURNS THE VALUE WHOSE [EFF-FROM, EFF-TO] RANGE CONTAINS THE   *
      * AS-OF DATE (TRADE DATE FOR FEES, BUSINESS DATE FOR RATES).      *
      * RULES: REF-BR-040, REF-BR-042, A-03 (ILLUSTRATIVE VALUES)       *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0400.
       ENVIRONMENT DIVISION.
       INPUT-OUTPUT SECTION.
       FILE-CONTROL.
           SELECT PARM-FILE ASSIGN TO REFPARM
               ORGANIZATION IS INDEXED
               ACCESS MODE IS DYNAMIC
               RECORD KEY IS PMF-KEY
               FILE STATUS IS WS-FS.
       DATA DIVISION.
       FILE SECTION.
       FD  PARM-FILE.
       01  PARM-FREC.
           05  PMF-KEY                  PIC X(24).
           05  FILLER                   PIC X(96).
       WORKING-STORAGE SECTION.
       01  WS-FS                        PIC X(2).
       01  WS-OPEN                      PIC X(1) VALUE 'N'.
       01  WS-EOF                       PIC X(1).
       COPY REFCPARM.
       LINKAGE SECTION.
       COPY REFCPLNK.
       PROCEDURE DIVISION USING REF-PARM-PARMS.
      *> RULE REF-BR-040 EFFECTIVE-FROM/TO RANGES, NO OVERLAPS PER ID
       0000-MAIN.
           MOVE '23' TO PP-RESULT
           MOVE 0 TO PP-VALUE
           IF WS-OPEN = 'N'
               OPEN INPUT PARM-FILE
               IF WS-FS NOT = '00'
                   MOVE '35' TO PP-RESULT
                   GOBACK
               END-IF
               MOVE 'Y' TO WS-OPEN
           END-IF
           MOVE PP-PARAM-ID TO PM-PARAM-ID
           MOVE ZEROS       TO PM-EFF-FROM
           MOVE PM-KEY      TO PMF-KEY
           MOVE 'N' TO WS-EOF
           START PARM-FILE KEY IS NOT LESS THAN PMF-KEY
               INVALID KEY MOVE 'Y' TO WS-EOF
           END-START
           PERFORM UNTIL WS-EOF = 'Y'
               READ PARM-FILE NEXT INTO REF-PARM-REC
                   AT END MOVE 'Y' TO WS-EOF
               END-READ
               IF WS-EOF = 'N'
                   IF PM-PARAM-ID NOT = PP-PARAM-ID
                       MOVE 'Y' TO WS-EOF
                   ELSE
                       IF PM-EFF-FROM <= PP-AS-OF-DATE AND
                          (PM-EFF-TO = 0 OR PM-EFF-TO >= PP-AS-OF-DATE)
                           MOVE PM-VALUE TO PP-VALUE
                           MOVE '00' TO PP-RESULT
                       END-IF
                   END-IF
               END-IF
           END-PERFORM
           GOBACK.
