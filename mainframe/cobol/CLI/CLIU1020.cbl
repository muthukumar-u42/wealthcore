      *================================================================*
      * CLIU1020 - ACCOUNT / CLIENT VERIFICATION DIGIT (LUHN)          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * VD-ID IS AC/CL + 8 DIGITS. LUHN (ISO 7812) OVER THE 8 DIGITS:  *
      * FROM THE RIGHT, POSITIONS 1,3,5,7 ARE DOUBLED (DIGITS OF THE   *
      * PRODUCT SUMMED), THE OTHERS ADDED; DIGIT = (10 - SUM MOD 10)   *
      * MOD 10. AC00004417 -> 2 (CLI-EX-1), AC00006120 -> 0,           *
      * AC00003388 -> 6. PRINTED AS AC00004417-2 ON STATEMENTS.        *
      * RESULT 00 OK, 12 NOT 8 DIGITS AFTER THE PREFIX.                *
      * RULES : CLI-BR-001                                              *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CLIU1020.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-I                         PIC S9(4) COMP.
       01  WS-V                         PIC S9(4) COMP.
       01  WS-SUM                       PIC S9(4) COMP.
       01  WS-POS                       PIC S9(4) COMP.
       LINKAGE SECTION.
       COPY CLICVDLK.
       PROCEDURE DIVISION USING CLI-VD-PARMS CLI-JW-PARMS.
      *> RULE CLI-BR-001 LUHN VERIFICATION DIGIT OVER THE 8 DIGITS
       0000-MAIN.
           MOVE '00' TO VD-RESULT
           MOVE 0 TO VD-CHECK-DIGIT WS-SUM
           IF VD-ID(3:8) NOT NUMERIC
               MOVE '12' TO VD-RESULT
               GOBACK
           END-IF
           MOVE 0 TO WS-POS
           PERFORM VARYING WS-I FROM 10 BY -1 UNTIL WS-I < 3
               ADD 1 TO WS-POS
               COMPUTE WS-V = FUNCTION NUMVAL(VD-ID(WS-I:1))
               IF FUNCTION MOD(WS-POS, 2) = 1
                   MULTIPLY 2 BY WS-V
               END-IF
               COMPUTE WS-SUM = WS-SUM + WS-V / 10
                              + FUNCTION MOD(WS-V, 10)
           END-PERFORM
           COMPUTE VD-CHECK-DIGIT =
               FUNCTION MOD(10 - FUNCTION MOD(WS-SUM, 10), 10)
           GOBACK.
