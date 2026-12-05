      *================================================================*
      * CSHWPOST - WORKING STORAGE FOR THE CSHPPOST PARAGRAPHS         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WS-PST-WORK.
           05  WS-CUR-PERIOD            PIC 9(6).
           05  WS-PST-END               PIC X(1).
           05  WS-PST-TYPE              PIC X(2).
           05  WS-PST-EVENT             PIC X(8).
           05  WS-PST-MVTYPE            PIC X(4).
           05  WS-PST-AMT               PIC S9(11)V99   COMP-3.
           05  WS-MV-CNT                PIC 9(9)        VALUE 0.
           05  WS-MV-HASH               PIC S9(15)V99   COMP-3 VALUE 0.
           05  WS-PST-ED-MTD            PIC -(8)9.9(6).
           05  WS-PST-ED-AMT            PIC -(10)9.99.
