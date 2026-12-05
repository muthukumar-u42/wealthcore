      *================================================================*
      * CSHSP001 - CASH BALANCE INQUIRY STORED PROCEDURE               *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CALLER : CLIENT PORTAL / ADVISOR WORKSTATION (CS03 EQUIVALENT).*
      * IN  : ACCOUNT, AS-OF DATE YYYYMMDD (BLANK = LATEST).           *
      * OUT : BALANCE DATE, CASH, SWEEP, MARGIN DEBIT, SHORT, PENDING  *
      *       CREDIT/DEBIT, AVAILABLE CASH (CSH-BR-001).               *
      * READ ONLY (IDEMPOTENT BY NATURE, WC-SP-004).                   *
      * RESULT : 0000 OK; 1404 ACCOUNT NOT FOUND; 8XXX TECHNICAL.      *
      * RULES  : CSH-BR-001, CSH-BR-022, WC-SP-002                     *
      *================================================================*
       IDENTIFICATION DIVISION.
       PROGRAM-ID. CSHSP001.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
           EXEC SQL INCLUDE SQLCA END-EXEC.
       COPY WCSPWS.
      *> HOST VARIABLES FOR CSHPSBAL (INLINE: GIXPP MIS-MAPS LINES WHEN
      *> A SECOND HOST-VARIABLE COPYBOOK IS INCLUDED IN WORKING-STORAGE)
       01  WS-H-ACCT                    PIC X(10).
       01  WS-H-ASOF                    PIC X(8).
       01  WS-H-ACCT-STATUS             PIC X(10).
       01  WS-H-ACCT-TYPE               PIC X(2).
       01  WS-H-BUS-DATE                PIC X(10).
       01  WS-H-CASH                    PIC S9(13)V99 COMP-3.
       01  WS-H-SWEEP                   PIC S9(13)V99 COMP-3.
       01  WS-H-MARGIN                  PIC S9(13)V99 COMP-3.
       01  WS-H-SHORT                   PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-CR                 PIC S9(13)V99 COMP-3.
       01  WS-H-PEND-DR                 PIC S9(13)V99 COMP-3.
       01  WS-AVAILABLE                 PIC S9(13)V99 COMP-3.
       01  WS-FOUND                     PIC X(1).
       01  WS-ED-AMT                    PIC -(12)9.99.
       LINKAGE SECTION.
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-AS-OF                      PIC X(8).
       01  P-BUS-DATE                   PIC X(10).
       01  P-CASH-BAL                   PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-SWEEP-BAL                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-MARGIN-BAL                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-SHORT-BAL                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-PENDING-CR                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-PENDING-DR                 PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-AVAILABLE                  PIC S9(13)V99
                                        SIGN LEADING SEPARATE.
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
       PROCEDURE DIVISION USING P-REQUEST-ID P-ACCOUNT-NO P-AS-OF
               P-BUS-DATE P-CASH-BAL P-SWEEP-BAL P-MARGIN-BAL
               P-SHORT-BAL P-PENDING-CR P-PENDING-DR P-AVAILABLE
               P-RESULT-CODE P-RESULT-MSG.
       0000-MAIN.
           MOVE SPACES TO P-RESULT-MSG P-BUS-DATE
           MOVE 0 TO P-CASH-BAL P-SWEEP-BAL P-MARGIN-BAL P-SHORT-BAL
                     P-PENDING-CR P-PENDING-DR P-AVAILABLE
           MOVE '0000' TO P-RESULT-CODE
           PERFORM 1000-CONNECT
           IF P-RESULT-CODE NOT = '0000'
               GOBACK
           END-IF
           MOVE P-ACCOUNT-NO TO WS-H-ACCT
           MOVE P-AS-OF      TO WS-H-ASOF
           PERFORM 2000-READ-BALANCE
           IF WS-FOUND = 'Y'
               MOVE WS-H-BUS-DATE TO P-BUS-DATE
               MOVE WS-H-CASH     TO P-CASH-BAL
               MOVE WS-H-SWEEP    TO P-SWEEP-BAL
               MOVE WS-H-MARGIN   TO P-MARGIN-BAL
               MOVE WS-H-SHORT    TO P-SHORT-BAL
               MOVE WS-H-PEND-CR  TO P-PENDING-CR
               MOVE WS-H-PEND-DR  TO P-PENDING-DR
               MOVE WS-AVAILABLE  TO P-AVAILABLE
               MOVE WS-AVAILABLE  TO WS-ED-AMT
               STRING 'ACCOUNT ' P-ACCOUNT-NO ' AVAILABLE ' WS-ED-AMT
                   DELIMITED BY SIZE INTO P-RESULT-MSG
           END-IF
           EXEC SQL ROLLBACK END-EXEC
           GOBACK.
       COPY WCSPPROC.
       COPY CSHPSBAL.
      *> GIXPP APPENDS ITS CURSOR-DECLARATION BLOCK (GO TO + PARAGRAPH)
      *> AFTER THE LAST LINE OF THE PROGRAM. KEEP THIS EMPTY PARAGRAPH
      *> LAST SO THAT BLOCK NEVER LANDS INSIDE A PERFORMED PARAGRAPH.
       9999-END-OF-PROGRAM.
           GOBACK.
