      *================================================================*
      * REFU0150 - SECURITY IDENTIFIER CHECK DIGITS (CUSIP / ISIN)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLED BY REFB1100 (VENDOR LOAD), REFSP015 (JAVA VALIDATE) AND *
      * THE RF01 MAINTENANCE SCREEN.                                   *
      * CUSP: CHARACTER VALUES 0-9, A=10..Z=35, *=36, @=37, #=38.      *
      *       EVERY SECOND CHARACTER (2,4,6,8) IS DOUBLED, THE DIGITS  *
      *       OF EACH PRODUCT ARE SUMMED, CHECK = (10 - SUM MOD 10)    *
      *       MOD 10. 99Z1TF10 -> 7 (REF-BR-001).                      *
      * ISIN: LETTERS EXPANDED TO TWO DIGITS (A=10..Z=35), THEN LUHN   *
      *       FROM THE RIGHTMOST DIGIT (REF-BR-002).                   *
      * RULES : REF-BR-001, REF-BR-002                                  *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFU0150.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-ALPHABET                  PIC X(39) VALUE
           '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ*@#'.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-J                         PIC S9(4) COMP.
       01  WS-V                         PIC S9(4) COMP.
       01  WS-SUM                       PIC S9(6) COMP.
       01  WS-CH                        PIC X(1).
       01  WS-DIGITS                    PIC X(24).
       01  WS-NDIG                      PIC S9(4) COMP.
       01  WS-TWO                       PIC 9(2).
       01  WS-DBL                       PIC X(1).
       LINKAGE SECTION.
       COPY REFCIDLK.
       PROCEDURE DIVISION USING REF-ID-PARMS.
       0000-MAIN.
           MOVE '00' TO ID-RESULT
           MOVE 'N'  TO ID-VALID
           MOVE 0    TO ID-CHECK-DIGIT
           EVALUATE ID-FUNCTION
               WHEN 'CUSP' PERFORM 1000-CUSIP
               WHEN 'ISIN' PERFORM 2000-ISIN
               WHEN OTHER  MOVE '16' TO ID-RESULT
           END-EVALUATE
           GOBACK.
      *> RULE REF-BR-001 CUSIP CHECK DIGIT (DOUBLE POSITIONS 2,4,6,8)
       1000-CUSIP.
           MOVE 0 TO WS-SUM
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 8
               MOVE ID-VALUE(WS-I:1) TO WS-CH
               PERFORM 8000-CHAR-VALUE
               IF ID-RESULT NOT = '00'
                   EXIT PARAGRAPH
               END-IF
               IF FUNCTION MOD(WS-I, 2) = 0
                   MULTIPLY 2 BY WS-V
               END-IF
               COMPUTE WS-SUM = WS-SUM + WS-V / 10
                              + FUNCTION MOD(WS-V, 10)
           END-PERFORM
           COMPUTE ID-CHECK-DIGIT =
               FUNCTION MOD(10 - FUNCTION MOD(WS-SUM, 10), 10)
           IF ID-VALUE(9:1) = ID-CHECK-DIGIT
               MOVE 'Y' TO ID-VALID
           END-IF.
      *> RULE REF-BR-002 ISIN LUHN OVER THE LETTER-EXPANDED STRING
       2000-ISIN.
           MOVE SPACES TO WS-DIGITS
           MOVE 0 TO WS-NDIG
           PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 11
               MOVE ID-VALUE(WS-I:1) TO WS-CH
               PERFORM 8000-CHAR-VALUE
               IF ID-RESULT NOT = '00' OR WS-V > 35
                   MOVE '12' TO ID-RESULT
                   EXIT PARAGRAPH
               END-IF
               IF WS-V > 9
                   MOVE WS-V TO WS-TWO
                   ADD 1 TO WS-NDIG
                   MOVE WS-TWO(1:1) TO WS-DIGITS(WS-NDIG:1)
                   ADD 1 TO WS-NDIG
                   MOVE WS-TWO(2:1) TO WS-DIGITS(WS-NDIG:1)
               ELSE
                   ADD 1 TO WS-NDIG
                   MOVE WS-CH TO WS-DIGITS(WS-NDIG:1)
               END-IF
           END-PERFORM
      *    LUHN: DOUBLE THE RIGHTMOST DIGIT AND EVERY SECOND ONE LEFT
           MOVE 0   TO WS-SUM
           MOVE 'Y' TO WS-DBL
           PERFORM VARYING WS-J FROM WS-NDIG BY -1 UNTIL WS-J < 1
               COMPUTE WS-V = FUNCTION NUMVAL(WS-DIGITS(WS-J:1))
               IF WS-DBL = 'Y'
                   MULTIPLY 2 BY WS-V
                   MOVE 'N' TO WS-DBL
               ELSE
                   MOVE 'Y' TO WS-DBL
               END-IF
               COMPUTE WS-SUM = WS-SUM + WS-V / 10
                              + FUNCTION MOD(WS-V, 10)
           END-PERFORM
           COMPUTE ID-CHECK-DIGIT =
               FUNCTION MOD(10 - FUNCTION MOD(WS-SUM, 10), 10)
           IF ID-VALUE(12:1) = ID-CHECK-DIGIT
               MOVE 'Y' TO ID-VALID
           END-IF.
       8000-CHAR-VALUE.
           MOVE 0 TO WS-V
           PERFORM VARYING WS-J FROM 1 BY 1
                   UNTIL WS-J > 39 OR WS-ALPHABET(WS-J:1) = WS-CH
               CONTINUE
           END-PERFORM
           IF WS-J > 39
               MOVE '12' TO ID-RESULT
           ELSE
               COMPUTE WS-V = WS-J - 1
           END-IF.
