      *================================================================*
      * CLIU2210 - NAME SIMILARITY FOR WATCH-LIST SCREENING            *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * NORMALISES BOTH NAMES (UPPER CASE, LETTERS AND SINGLE SPACES   *
      * ONLY), THEN RETURNS                                            *
      *  JW-SCORE        JARO-WINKLER SIMILARITY 0.0000-1.0000         *
      *                  (PREFIX SCALE 0.1, PREFIX UP TO 4)            *
      *  JW-TOKENS-EQUAL Y WHEN BOTH NAMES HAVE THE SAME SET OF TOKENS *
      *                  IN ANY ORDER (UP TO 8 TOKENS)                 *
      * CLIB2200 FLAGS A HIT AT JW >= 0.92, OR TOKENS EQUAL WITH THE   *
      * SAME DATE OF BIRTH (CLI-BR-021).                               *
      * RULES : CLI-BR-021                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIU2210.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-S1                        PIC X(60).
       01  WS-S2                        PIC X(60).
       01  WS-L1                        PIC S9(4) COMP.
       01  WS-L2                        PIC S9(4) COMP.
       01  WS-IN                        PIC X(60).
       01  WS-OUT                       PIC X(60).
       01  WS-OLEN                      PIC S9(4) COMP.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-K                         PIC S9(4) COMP.
       01  WS-LO                        PIC S9(4) COMP.
       01  WS-HI                        PIC S9(4) COMP.
       01  WS-WIN                       PIC S9(4) COMP.
       01  WS-M                         PIC S9(4) COMP.
       01  WS-T                         PIC S9(4) COMP.
       01  WS-P                         PIC S9(4) COMP.
       01  WS-CH                        PIC X(1).
       01  WS-PREV-SP                   PIC X(1).
       01  WS-JARO                      PIC 9V9(8).
       01  WS-JW                        PIC 9V9(8).
       01  WS-DM                        PIC 9(4).
       01  WS-DL1                       PIC 9(4).
       01  WS-DL2                       PIC 9(4).
       01  WS-DNUM                      PIC 9(4).
       01  WS-DDEN                      PIC 9(4).
       01  WS-R1                        PIC 9V9(8).
       01  WS-R2                        PIC 9V9(8).
       01  WS-R3                        PIC 9V9(8).
       01  WS-FLAG1                     PIC X(60).
       01  WS-FLAG2                     PIC X(60).
       01  WS-TOK-TABLES.
           05  WS-TA OCCURS 8 TIMES     PIC X(30).
           05  WS-TB OCCURS 8 TIMES     PIC X(30).
       01  WS-NA                        PIC S9(4) COMP.
       01  WS-NB                        PIC S9(4) COMP.
       01  WS-PTR                       PIC S9(4) COMP.
       01  WS-TOK                       PIC X(30).
       01  WS-FOUND                     PIC X(1).
       LINKAGE SECTION.
       COPY CLICVDLK.
       PROCEDURE DIVISION USING CLI-VD-PARMS CLI-JW-PARMS.
       0000-MAIN.
           MOVE JW-NAME-1 TO WS-IN
           PERFORM 1000-NORMALISE
           MOVE WS-OUT TO WS-S1
           MOVE WS-OLEN TO WS-L1
           MOVE JW-NAME-2 TO WS-IN
           PERFORM 1000-NORMALISE
           MOVE WS-OUT TO WS-S2
           MOVE WS-OLEN TO WS-L2
           MOVE 0 TO JW-SCORE
           MOVE 'N' TO JW-TOKENS-EQUAL
           IF WS-L1 = 0 OR WS-L2 = 0
               GOBACK
           END-IF
           PERFORM 2000-JARO-WINKLER
           PERFORM 3000-TOKEN-SETS
           GOBACK.
       1000-NORMALISE.
           MOVE SPACES TO WS-OUT
           MOVE 0 TO WS-OLEN
           MOVE 'Y' TO WS-PREV-SP
           MOVE FUNCTION UPPER-CASE(WS-IN) TO WS-IN
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 60
               MOVE WS-IN(WS-I:1) TO WS-CH
               EVALUATE TRUE
                   WHEN WS-CH >= 'A' AND WS-CH <= 'Z'
                       ADD 1 TO WS-OLEN
                       MOVE WS-CH TO WS-OUT(WS-OLEN:1)
                       MOVE 'N' TO WS-PREV-SP
                   WHEN WS-PREV-SP = 'N'
      *                ANY SEPARATOR (SPACE, COMMA, HYPHEN, DOT) -> ONE
                       ADD 1 TO WS-OLEN
                       MOVE SPACE TO WS-OUT(WS-OLEN:1)
                       MOVE 'Y' TO WS-PREV-SP
               END-EVALUATE
           END-PERFORM
           IF WS-OLEN > 0 AND WS-OUT(WS-OLEN:1) = SPACE
               SUBTRACT 1 FROM WS-OLEN
           END-IF.
      *> RULE CLI-BR-021 JARO-WINKLER SIMILARITY
       2000-JARO-WINKLER.
           MOVE SPACES TO WS-FLAG1 WS-FLAG2
           COMPUTE WS-WIN = FUNCTION MAX(WS-L1, WS-L2) / 2 - 1
           IF WS-WIN < 0
               MOVE 0 TO WS-WIN
           END-IF
           MOVE 0 TO WS-M
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L1
               COMPUTE WS-LO = FUNCTION MAX(1, WS-I - WS-WIN)
               COMPUTE WS-HI = FUNCTION MIN(WS-L2, WS-I + WS-WIN)
               PERFORM VARYING WS-J FROM WS-LO BY 1 UNTIL WS-J > WS-HI
                   IF WS-FLAG2(WS-J:1) = SPACE AND
                      WS-S1(WS-I:1) = WS-S2(WS-J:1)
                       MOVE 'M' TO WS-FLAG1(WS-I:1) WS-FLAG2(WS-J:1)
                       ADD 1 TO WS-M
                       EXIT PERFORM
                   END-IF
               END-PERFORM
           END-PERFORM
           IF WS-M = 0
               EXIT PARAGRAPH
           END-IF
      *    TRANSPOSITIONS: MATCHED CHARACTERS OUT OF ORDER, HALVED
           MOVE 0 TO WS-T
           MOVE 1 TO WS-K
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-L1
               IF WS-FLAG1(WS-I:1) = 'M'
                   PERFORM UNTIL WS-FLAG2(WS-K:1) = 'M'
                       ADD 1 TO WS-K
                   END-PERFORM
                   IF WS-S1(WS-I:1) NOT = WS-S2(WS-K:1)
                       ADD 1 TO WS-T
                   END-IF
                   ADD 1 TO WS-K
               END-IF
           END-PERFORM
      *    EACH RATIO COMPUTED SEPARATELY TO KEEP 8 DECIMALS
           MOVE WS-M TO WS-DM
           MOVE WS-L1 TO WS-DL1
           MOVE WS-L2 TO WS-DL2
           COMPUTE WS-DNUM = WS-DM * 2 - WS-T
           COMPUTE WS-DDEN = WS-DM * 2
           COMPUTE WS-R1 ROUNDED = WS-DM / WS-DL1
           COMPUTE WS-R2 ROUNDED = WS-DM / WS-DL2
           COMPUTE WS-R3 ROUNDED = WS-DNUM / WS-DDEN
           COMPUTE WS-JARO ROUNDED = (WS-R1 + WS-R2 + WS-R3) / 3
           MOVE 0 TO WS-P
           PERFORM VARYING WS-I FROM 1 BY 1
                   UNTIL WS-I > 4 OR WS-I > WS-L1 OR WS-I > WS-L2
                      OR WS-S1(WS-I:1) NOT = WS-S2(WS-I:1)
               ADD 1 TO WS-P
           END-PERFORM
           MOVE WS-P TO WS-DM
           COMPUTE WS-R3 = 1 - WS-JARO
           COMPUTE WS-R3 ROUNDED = WS-R3 * WS-DM / 10
           COMPUTE WS-JW = WS-JARO + WS-R3
           COMPUTE JW-SCORE ROUNDED = WS-JW.
       3000-TOKEN-SETS.
           MOVE SPACES TO WS-TOK-TABLES
           MOVE 0 TO WS-NA WS-NB
           MOVE 1 TO WS-PTR
           PERFORM UNTIL WS-PTR > WS-L1 OR WS-NA = 8
               MOVE SPACES TO WS-TOK
               UNSTRING WS-S1(1:WS-L1) DELIMITED BY SPACE INTO WS-TOK
                   WITH POINTER WS-PTR
               END-UNSTRING
               IF WS-TOK NOT = SPACES
                   ADD 1 TO WS-NA
                   MOVE WS-TOK TO WS-TA(WS-NA)
               END-IF
           END-PERFORM
           MOVE 1 TO WS-PTR
           PERFORM UNTIL WS-PTR > WS-L2 OR WS-NB = 8
               MOVE SPACES TO WS-TOK
               UNSTRING WS-S2(1:WS-L2) DELIMITED BY SPACE INTO WS-TOK
                   WITH POINTER WS-PTR
               END-UNSTRING
               IF WS-TOK NOT = SPACES
                   ADD 1 TO WS-NB
                   MOVE WS-TOK TO WS-TB(WS-NB)
               END-IF
           END-PERFORM
           IF WS-NA NOT = WS-NB
               EXIT PARAGRAPH
           END-IF
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > WS-NA
               MOVE 'N' TO WS-FOUND
               PERFORM VARYING WS-J FROM 1 BY 1 UNTIL WS-J > WS-NB
                   IF WS-TA(WS-I) = WS-TB(WS-J)
                       MOVE 'Y' TO WS-FOUND
                   END-IF
               END-PERFORM
               IF WS-FOUND = 'N'
                   EXIT PARAGRAPH
               END-IF
           END-PERFORM
           MOVE 'Y' TO JW-TOKENS-EQUAL.
