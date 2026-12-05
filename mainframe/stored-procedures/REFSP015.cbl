      *================================================================*
      * REFSP015 - CUSIP VALIDATE STORED PROCEDURE                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT ONBOARDING / ACATS INTAKE / MARKET DATA GATEWAY*
      * IN  : 8 OR 9 CHARACTER CUSIP.                                  *
      * OUT : CHECK DIGIT, VALID FLAG (9 CHARACTERS: DIGIT MATCHES;    *
      *       8 CHARACTERS: ALWAYS N - THE CHECK DIGIT IS RETURNED),   *
      *       THE FULL CUSIP AND THE US ISIN BUILT FROM IT.            *
      * NO DATABASE ACCESS: SAME ARITHMETIC AS THE BATCH LOAD          *
      * (REFU0150), SO JAVA AND COBOL CAN NEVER DISAGREE.              *
      * RESULT : 0000 VALID; 1001 CHECK DIGIT MISMATCH (REF-BR-001);   *
      *          1002 8-CHARACTER BASE (DIGIT RETURNED); 1012 INVALID  *
      *          CHARACTER.                                            *
      * RULES  : REF-BR-001, REF-BR-002                                *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. REFSP015.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01  WS-LEN                       PIC S9(4) COMP.
       COPY REFCIDLK.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-CUSIP-IN                   PIC X(9).
       01  P-CHECK-DIGIT                PIC X(1).
       01  P-VALID                      PIC X(1).
       01  P-CUSIP                      PIC X(9).
       01  P-ISIN                       PIC X(12).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-CUSIP-IN P-CHECK-DIGIT
               P-VALID P-CUSIP P-ISIN P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-CHECK-DIGIT P-CUSIP P-ISIN P-RESULT-MSG
           MOVE 'N'    TO P-VALID
           MOVE '0000' TO P-RESULT-CODE
           MOVE 0 TO WS-LEN
           INSPECT FUNCTION REVERSE(P-CUSIP-IN)
               TALLYING WS-LEN FOR LEADING SPACES
           COMPUTE WS-LEN = 9 - WS-LEN
           IF WS-LEN < 8
               MOVE '1012' TO P-RESULT-CODE
               STRING 'REF-BR-001 CUSIP MUST HAVE 8 OR 9 CHARACTERS'
                   DELIMITED BY SIZE INTO P-RESULT-MSG
               GOBACK
           END-IF
      *> RULE REF-BR-001 CUSIP CHECK DIGIT
           MOVE 'CUSP' TO ID-FUNCTION
           MOVE FUNCTION UPPER-CASE(P-CUSIP-IN) TO ID-VALUE
           CALL 'REFU0150' USING REF-ID-PARMS
           IF ID-RESULT NOT = '00'
               MOVE '1012' TO P-RESULT-CODE
               STRING 'REF-BR-001 INVALID CHARACTER IN CUSIP '
                      P-CUSIP-IN DELIMITED BY SIZE INTO P-RESULT-MSG
               GOBACK
           END-IF
           MOVE ID-CHECK-DIGIT TO P-CHECK-DIGIT
           MOVE ID-VALUE(1:8)  TO P-CUSIP
           MOVE ID-CHECK-DIGIT TO P-CUSIP(9:1)
      *> RULE REF-BR-002 ISIN = US + CUSIP + LUHN DIGIT
           MOVE 'ISIN' TO ID-FUNCTION
           MOVE SPACES TO ID-VALUE
           STRING 'US' P-CUSIP DELIMITED BY SIZE INTO ID-VALUE
           CALL 'REFU0150' USING REF-ID-PARMS
           MOVE ID-VALUE(1:11) TO P-ISIN
           MOVE ID-CHECK-DIGIT TO P-ISIN(12:1)
           EVALUATE TRUE
               WHEN WS-LEN = 8
                   MOVE '1002' TO P-RESULT-CODE
                   STRING 'CHECK DIGIT FOR ' P-CUSIP-IN(1:8) ' IS '
                          P-CHECK-DIGIT DELIMITED BY SIZE
                          INTO P-RESULT-MSG
               WHEN P-CUSIP-IN(9:1) = P-CHECK-DIGIT
                   MOVE 'Y' TO P-VALID
                   STRING 'CUSIP ' P-CUSIP ' VALID, ISIN ' P-ISIN
                          DELIMITED BY SIZE INTO P-RESULT-MSG
               WHEN OTHER
                   MOVE '1001' TO P-RESULT-CODE
                   STRING 'REF-BR-001 CHECK DIGIT MISMATCH: EXPECTED '
                          P-CHECK-DIGIT DELIMITED BY SIZE
                          INTO P-RESULT-MSG
           END-EVALUATE
           GOBACK.
