      *================================================================*
      * ADVCSPLT - SPLIT AGREEMENT KSDS WCx.ADV.SPLITAGR.KSDS LRECL 200 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  ADV-SPLIT-REC.
           05  SA-KEY.
               10  SA-REP-CODE          PIC X(8).
               10  SA-EFF-FROM          PIC 9(8).
           05  SA-AGREEMENT-ID          PIC X(12).
           05  SA-EFF-TO                PIC 9(8).
           05  SA-STATUS                PIC X(8).
           05  SA-LEG-CNT               PIC 9(1).
           05  SA-LEG                   OCCURS 4 TIMES.
               10  SA-LEG-ADV           PIC X(8).
               10  SA-LEG-ROLE          PIC X(1).
               10  SA-LEG-PCT           PIC S9(3)V9(4)  COMP-3.
           05  FILLER                   PIC X(103).
