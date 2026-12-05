      *================================================================*
      * REFCPRIC - DAILY PRICE KSDS WCx.REF.PRICEDLY.KSDS  LRECL 200   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * KEY SECURITY + PRICE DATE. ONE RECORD PER ACTIVE SECURITY PER  *
      * BUSINESS DAY: THE HIERARCHY WINNER (REF-BR-020) OR THE PRIOR   *
      * CLOSE CARRIED FORWARD (TYPE CF).                               *
      * PR-STATUS LD LOADED, OK VALIDATED, PR PENDING REVIEW (PRIOR    *
      * PRICE STAYS IN USE), CF CARRIED FORWARD, RJ REJECTED.          *
      *================================================================*
       01  REF-PRICE-REC.
           05  PR-KEY.
               10  PR-SECURITY-ID       PIC X(12).
               10  PR-PRICE-DATE        PIC 9(8).
           05  PR-SOURCE                PIC X(4).
           05  PR-SOURCE-RANK           PIC 9(1).
           05  PR-PRICE-TYPE            PIC X(6).
           05  PR-PRICE                 PIC S9(9)V9(6)  COMP-3.
           05  PR-STATUS                PIC X(2).
           05  PR-PREV-PRICE            PIC S9(9)V9(6)  COMP-3.
           05  PR-PREV-ADJ              PIC S9(9)V9(6)  COMP-3.
           05  PR-CHANGE-PCT            PIC S9(5)V9(4)  COMP-3.
           05  PR-TOLERANCE-PCT         PIC S9(3)V9(2)  COMP-3.
           05  PR-ALT-SOURCE            PIC X(4).
           05  PR-ALT-PRICE             PIC S9(9)V9(6)  COMP-3.
           05  PR-XSRC-FLAG             PIC X(1).
           05  PR-SPLIT-NEW             PIC 9(5).
           05  PR-SPLIT-OLD             PIC 9(5).
           05  PR-UNCHANGED-DAYS        PIC 9(3).
           05  PR-STALE-FLAG            PIC X(2).
           05  PR-VOLUME                PIC 9(11).
           05  PR-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(80).
