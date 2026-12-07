      *================================================================*
      * ORDCSHVR - HOST VARIABLES FOR THE ONLINE SUITABILITY PARAGRAPHS*
      *            (ORDCPSUI) - ORDSP001 SUBMIT AND ORDSP004 WHAT-IF   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
      * THE INCLUDING PROGRAM ALSO INCLUDES ORDCSUIT (NOT NESTED HERE: *
      * GIXPP INLINES A NESTED MEMBER AND COBC THEN ADDS IT AGAIN).    *
       01  WS-S-ACCT                    PIC X(10).
       01  WS-S-SEC                     PIC X(12).
       01  WS-S-TOL                     PIC S9(9) COMP-3.
       01  WS-S-OBJ                     PIC X(12).
       01  WS-S-HORIZON                 PIC S9(9) COMP-3.
       01  WS-S-LIQ                     PIC X(4).
       01  WS-S-CONC                    PIC X(1).
       01  WS-S-PROF                    PIC X(10).
       01  WS-S-AGE                     PIC S9(9) COMP-3.
       01  WS-S-AVG-EQ                  PIC S9(13)V99 COMP-3.
       01  WS-S-PURCH                   PIC S9(13)V99 COMP-3.
       01  WS-S-COSTS                   PIC S9(11)V99 COMP-3.
       01  WS-S-CLASS                   PIC S9(9) COMP-3.
       01  WS-S-SUBTYPE                 PIC X(12).
       01  WS-S-ASSET                   PIC X(2).
       01  WS-S-ISSUER                  PIC X(20).
       01  WS-S-MAT                     PIC X(10).
       01  WS-S-LAST                    PIC S9(9)V9(6) COMP-3.
       01  WS-S-ACCT-MV                 PIC S9(13)V99 COMP-3.
       01  WS-S-ISSUER-MV               PIC S9(13)V99 COMP-3.
       01  WS-S-CASH                    PIC S9(13)V99 COMP-3.
       01  WS-S-PRICE                   PIC S9(9)V9(6) COMP-3.
       01  WS-S-PRINCIPAL               PIC S9(13)V99 COMP-3.
       01  WS-S-RULES                   PIC X(60).
       01  WS-S-RULE-ID                 PIC X(10).
       01  WS-S-RULE-CODE               PIC X(4).
       01  WS-S-I                       PIC S9(4) COMP-5.
       01  WS-S-PTR                     PIC S9(4) COMP-5.
       01  WS-S-TODAY                   PIC X(21).
