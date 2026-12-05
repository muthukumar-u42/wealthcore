      *================================================================*
      * REFCPEXC - PRICE EXCEPTION RECORD (PRCEXCP GDG)  LRECL 150     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WORKLIST FOR THE PRICING ANALYST (RF05). ONE LINE PER RULE HIT.*
      *================================================================*
       01  REF-PRICE-EXCP.
           05  PX-SECURITY-ID           PIC X(12).
           05  PX-PRICE-DATE            PIC 9(8).
           05  PX-RULE-ID               PIC X(10).
           05  PX-SEVERITY              PIC 9(2).
           05  PX-PRICE                 PIC S9(9)V9(6)  COMP-3.
           05  PX-PREV-PRICE            PIC S9(9)V9(6)  COMP-3.
           05  PX-CHANGE-PCT            PIC S9(5)V9(4)  COMP-3.
           05  PX-ALT-PRICE             PIC S9(9)V9(6)  COMP-3.
           05  PX-MESSAGE               PIC X(60).
           05  PX-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(13).
