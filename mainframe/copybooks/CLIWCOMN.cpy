      *================================================================*
      * CLIWCOMN - CLI BATCH COMMON WORKING STORAGE (ACCOUNT TABLE,    *
      *            CLIENT-TO-ACCOUNT OPERATIONS, DATE ARITHMETIC)       *
      *            PAIRED WITH PROCEDURE COPYBOOK CLIPCOMN              *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WS-ACT-TAB.
           05  WS-ACT-N                 PIC S9(4) COMP VALUE 0.
           05  WS-ACT-E OCCURS 3000 TIMES.
               10  AT-ACCOUNT           PIC X(10).
               10  AT-CLIENT            PIC X(10).
               10  AT-OPEN-DATE         PIC 9(8).
               10  AT-BRANCH            PIC X(6).
               10  AT-ADVISOR           PIC X(8).
               10  AT-STATUS            PIC X(8).
       01  WS-ACT-OP                    PIC X(4).
       01  WS-RST-CODE                  PIC X(8).
       01  WS-RST-EXPIRY                PIC 9(8).
       01  WS-NEW-STATUS                PIC X(8).
       01  WS-AX                        PIC S9(4) COMP.
       01  WS-RX                        PIC S9(4) COMP.
       01  WS-ACT-CHANGED               PIC X(1).
       01  WS-ACT-HITS                  PIC 9(4).
       01  WS-FS-ACT                    PIC X(2).
       01  WS-FS-CLT                    PIC X(2).
       01  WS-EARLIEST-OPEN             PIC 9(8).
       01  WS-FIRST-BRANCH              PIC X(6).
       01  WS-FIRST-ADVISOR             PIC X(8).
       01  WS-ACCT-BEFORE               PIC X(600).
       01  WS-DT-IN                     PIC 9(8).
       01  WS-DT-OUT                    PIC 9(8).
       01  WS-DT-MONTHS                 PIC S9(4) COMP.
       01  WS-DT-DAYS                   PIC S9(5) COMP.
       01  WS-DT-TOTM                   PIC S9(7) COMP.
       01  WS-DT-PARTS.
           05  WS-DT-Y                  PIC 9(4).
           05  WS-DT-M                  PIC 9(2).
           05  WS-DT-D                  PIC 9(2).
       01  WS-DT-NUM REDEFINES WS-DT-PARTS PIC 9(8).
