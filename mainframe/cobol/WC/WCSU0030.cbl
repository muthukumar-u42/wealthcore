      *================================================================*
      * PROGRAM : WCSU0030                                             *
      * TITLE   : INTERFACE FILE HEADER/TRAILER CONTROL SERVICE         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * FH-CTL-FUNCTION                                                *
      *   'HDR ' BUILD A HEADER FROM THE CONTEXT                       *
      *   'TRL ' BUILD A TRAILER FROM THE ACCUMULATED COUNT/HASH        *
      *   'ACC ' ACCUMULATE ONE DATA RECORD (AMOUNT + KEY HASH)        *
      *   'CHKH' VALIDATE AN INCOMING HEADER (FILE ID, BUSINESS DATE)  *
      *   'CHKT' VALIDATE AN INCOMING TRAILER AGAINST ACCUMULATED      *
      * RULES: WC-TRC-002 (MISMATCH -> CALLER ABENDS U0100), CTR-BR-009 *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. WCSU0030.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-KEY-NUM                   PIC 9(18).
       01  WS-I                         PIC S9(4) COMP.
       01  WS-DIGITS                    PIC X(18).
       01  WS-D                         PIC S9(4) COMP.
       LINKAGE SECTION.
       COPY WCFHCTL.
       COPY WCFILHDR.
       PROCEDURE DIVISION USING FH-CTL WC-FILHDR-REC.
       0000-MAIN.
           MOVE '00' TO FH-CTL-RESULT
           MOVE SPACES TO FH-CTL-MESSAGE
           EVALUATE FH-CTL-FUNCTION
               WHEN 'HDR '
                   MOVE 0 TO FH-CTL-COUNT FH-CTL-HASH FH-CTL-KEY-HASH
                   PERFORM 1000-BUILD
                   SET FH-IS-HEADER TO TRUE
               WHEN 'TRL '
                   PERFORM 1000-BUILD
                   SET FH-IS-TRAILER TO TRUE
               WHEN 'ACC '
                   PERFORM 2000-ACCUMULATE
               WHEN 'CHKH'
                   PERFORM 3000-CHECK-HEADER
               WHEN 'CHKT'
                   PERFORM 4000-CHECK-TRAILER
               WHEN OTHER
                   MOVE '99' TO FH-CTL-RESULT
           END-EVALUATE
           GOBACK.
       1000-BUILD.
           MOVE SPACES             TO WC-FILHDR-REC
           MOVE FH-CTL-FILE-ID     TO FH-FILE-ID
           MOVE FH-CTL-BUS-DATE    TO FH-BUS-DATE
           MOVE FH-CTL-RUN-ID      TO FH-RUN-ID
           MOVE FH-CTL-JOB         TO FH-PRODUCER-JOB
           MOVE 200                TO FH-LAYOUT-VER
           MOVE FH-CTL-COUNT       TO FH-REC-COUNT
           MOVE FH-CTL-HASH        TO FH-HASH-TOTAL
           MOVE FH-CTL-KEY-HASH    TO FH-KEY-HASH
           MOVE FH-CTL-TIMESTAMP   TO FH-CREATE-TS.
      *> RULE CTR-BR-009 COUNT, AMOUNT HASH AND KEY HASH PER DATA RECORD
       2000-ACCUMULATE.
           ADD 1 TO FH-CTL-COUNT
           ADD FH-CTL-AMOUNT TO FH-CTL-HASH
           MOVE ZERO TO WS-KEY-NUM
           MOVE ZEROS TO WS-DIGITS
           MOVE 18 TO WS-D
           PERFORM VARYING WS-I FROM 40 BY -1
                   UNTIL WS-I < 1 OR WS-D < 1
               IF FH-CTL-KEY(WS-I:1) IS NUMERIC
                   MOVE FH-CTL-KEY(WS-I:1) TO WS-DIGITS(WS-D:1)
                   SUBTRACT 1 FROM WS-D
               END-IF
           END-PERFORM
           MOVE WS-DIGITS TO WS-KEY-NUM
           COMPUTE FH-CTL-KEY-HASH =
               FUNCTION MOD(FH-CTL-KEY-HASH + WS-KEY-NUM,
                            999999999999999989).
       3000-CHECK-HEADER.
           IF NOT FH-IS-HEADER
               MOVE '10' TO FH-CTL-RESULT
               MOVE 'FIRST RECORD IS NOT A WCFILHDR HEADER'
                 TO FH-CTL-MESSAGE
           ELSE
               IF FH-CTL-FILE-ID NOT = SPACES AND
                  FH-FILE-ID NOT = FH-CTL-FILE-ID
                   MOVE '11' TO FH-CTL-RESULT
                   STRING 'FILE ID ' FH-FILE-ID ' EXPECTED '
                          FH-CTL-FILE-ID DELIMITED BY SIZE
                          INTO FH-CTL-MESSAGE
               END-IF
               IF FH-BUS-DATE NOT = FH-CTL-BUS-DATE
                   MOVE '12' TO FH-CTL-RESULT
                   STRING 'HEADER BUSINESS DATE ' FH-BUS-DATE
                          ' EXPECTED ' FH-CTL-BUS-DATE
                          DELIMITED BY SIZE INTO FH-CTL-MESSAGE
               END-IF
           END-IF
           MOVE 0 TO FH-CTL-COUNT FH-CTL-HASH FH-CTL-KEY-HASH.
      *> RULE WC-TRC-002 RECORD COUNT AND HASH TOTAL MUST AGREE
       4000-CHECK-TRAILER.
           IF NOT FH-IS-TRAILER
               MOVE '20' TO FH-CTL-RESULT
               MOVE 'TRAILER MISSING' TO FH-CTL-MESSAGE
           ELSE
               IF FH-REC-COUNT NOT = FH-CTL-COUNT
                   MOVE '21' TO FH-CTL-RESULT
                   STRING 'TRAILER COUNT ' FH-REC-COUNT ' READ '
                          FH-CTL-COUNT DELIMITED BY SIZE
                          INTO FH-CTL-MESSAGE
               ELSE
                   IF FH-HASH-TOTAL NOT = FH-CTL-HASH
                       MOVE '22' TO FH-CTL-RESULT
                       MOVE 'TRAILER HASH TOTAL MISMATCH'
                         TO FH-CTL-MESSAGE
                   END-IF
               END-IF
           END-IF.
