      *================================================================*
      * REFCPXT  - DAILY PRICE EXTRACT RECORD (JREFPRXT / REFB2600)    *
      *            WCx.REF.JREFPRXT.PRICEXT(+1)  LRECL 120, FB         *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * HD HEADER (FILE ID, BUSINESS DATE, RUN), DT ONE PER PRICE OF   *
      * THE BUSINESS DATE, TL TRAILER (COUNT, HASH TOTAL OF PRICES).   *
      * DISPLAY NUMERICS SO THE PORTAL / PG LOADERS NEED NO PACKED     *
      * DECIMAL DECODING. PX-USABLE 'N' WHILE A PRICE IS PENDING       *
      * REVIEW (REF-BR-021): VALUATION KEEPS THE PRIOR PRICE.          *
      *================================================================*
       01  REF-PRICEXT-REC.
           05  PX-REC-TYPE              PIC X(2).
               88  PX-HEADER                VALUE 'HD'.
               88  PX-DETAIL                VALUE 'DT'.
               88  PX-TRAILER               VALUE 'TL'.
           05  PX-DETAIL-AREA.
               10  PX-SECURITY-ID       PIC X(12).
               10  PX-PRICE-DATE        PIC 9(8).
               10  PX-PRICE             PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
               10  PX-PREV-PRICE        PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
               10  PX-CHANGE-PCT        PIC S9(5)V9(4)
                                        SIGN LEADING SEPARATE.
               10  PX-SOURCE            PIC X(4).
               10  PX-SOURCE-RANK       PIC 9(1).
               10  PX-PRICE-TYPE        PIC X(6).
               10  PX-STATUS            PIC X(2).
               10  PX-STALE-FLAG        PIC X(2).
               10  PX-UNCHANGED-DAYS    PIC 9(3).
               10  PX-USABLE            PIC X(1).
               10  FILLER               PIC X(37).
           05  PX-HEADER-AREA REDEFINES PX-DETAIL-AREA.
               10  PX-FILE-ID           PIC X(10).
               10  PX-BUS-DATE          PIC 9(8).
               10  PX-RUN-ID            PIC X(16).
               10  FILLER               PIC X(84).
           05  PX-TRAILER-AREA REDEFINES PX-DETAIL-AREA.
               10  PX-TL-COUNT          PIC 9(7).
               10  PX-TL-HASH           PIC S9(13)V9(6)
                                        SIGN LEADING SEPARATE.
               10  PX-TL-HELD           PIC 9(7).
               10  FILLER               PIC X(84).
