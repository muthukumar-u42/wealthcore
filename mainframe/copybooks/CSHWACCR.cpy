      *================================================================*
      * CSHWACCR - WORKING STORAGE FOR THE CSHPACCR PARAGRAPHS         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WS-ACC-WORK.
           05  WS-INT                   PIC S9(9)  COMP.
           05  WS-THRU-ALL              PIC 9(8).
           05  WS-THRU-1                PIC 9(8).
           05  WS-THRU-2                PIC 9(8).
           05  WS-START-2               PIC 9(8).
           05  WS-PERIOD-1              PIC 9(6).
           05  WS-PERIOD-2              PIC 9(6).
           05  WS-ACC-ACCOUNT           PIC X(10).
           05  WS-ACC-TYPE              PIC X(2).
           05  WS-ACC-BASIS             PIC X(4).
           05  WS-ACC-PERIOD            PIC 9(6).
           05  WS-ACC-START             PIC 9(8).
           05  WS-ACC-THRU              PIC 9(8).
           05  WS-ACC-NEW               PIC X(1).
           05  WS-ACC-BAL               PIC S9(13)V99   COMP-3.
           05  WS-ACC-RATE              PIC S9(3)V9(6)  COMP-3.
           05  WS-ACC-TOTAL             PIC S9(11)V9(6) COMP-3 VALUE 0.
           05  WS-ED-BAL                PIC -(11)9.99.
           05  WS-ED-RATE               PIC -(2)9.9(6).
           05  WS-ED-MTD                PIC -(8)9.9(6).
