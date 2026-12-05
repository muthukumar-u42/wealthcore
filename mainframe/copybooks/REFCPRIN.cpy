      *================================================================*
      * REFCPRIN - VENDOR EOD PRICE INPUT (PRICEIN) LRECL 200          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LANDED BY THE MARKET DATA GATEWAY (CSV -> FIXED, WCFILHDR).    *
      * PI-SOURCE: XCLS PRIMARY OFFICIAL CLOSE, CONS CONSOLIDATED LAST,*
      * MIDQ COMPOSITE BID/ASK MID, EVLA / EVLB EVALUATED VENDOR A / B,*
      * LTRD BOND LAST TRADE (PI-TRADE-DATE), NAVP FUND NAV,           *
      * MANL MANUAL OVERRIDE (REF-BR-021 CHECKER-APPROVED).            *
      * SORT KEY (REFSPRCV): SECURITY 3,12  RANK 70,1 (VALIDATED FILE)  *
      *================================================================*
       01  REF-PRICEIN-REC.
           05  PI-REC-TYPE              PIC X(2).
           05  PI-SECURITY-ID           PIC X(12).
           05  PI-SOURCE                PIC X(4).
           05  PI-PRICE-DATE            PIC 9(8).
           05  PI-PRICE                 PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
           05  PI-VOLUME                PIC 9(11).
           05  PI-TRADE-DATE            PIC 9(8).
           05  PI-APPROVED-BY           PIC X(8).
      *    SET BY REFB2100 FROM THE ASSET-CLASS HIERARCHY (REF-BR-020)
           05  PI-SOURCE-RANK           PIC 9(1).
           05  FILLER                   PIC X(130).
