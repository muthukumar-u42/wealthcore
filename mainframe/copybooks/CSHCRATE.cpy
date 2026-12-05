      *================================================================*
      * CSHCRATE - RATE TIER KSDS WCx.CSH.RATETIER.KSDS  LRECL 80      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SW TIERS: RT-RATE IS THE ANNUAL SWEEP RATE IN PERCENT, APPLIED *
      * TO THE WHOLE BALANCE (NON-BLENDED, CSH-BR-011).                *
      * MI TIERS: RT-RATE IS THE SPREAD IN PERCENT ADDED TO THE REF    *
      * PARAMETER WC_BASE_RATE (CSH-BR-020); MAY BE NEGATIVE.          *
      * A TIER APPLIES WHEN BALANCE >= RT-FLOOR; HIGHEST FLOOR WINS.   *
      *================================================================*
       01  CSH-RATE-TIER-REC.
           05  RT-KEY.
               10  RT-TYPE              PIC X(2).
               10  RT-TIER-SEQ          PIC 9(2).
           05  RT-FLOOR                 PIC S9(13)V99   COMP-3.
           05  RT-RATE                  PIC S9(3)V9(6)  COMP-3.
           05  RT-EFF-FROM              PIC 9(8).
           05  RT-DESCRIPTION           PIC X(40).
           05  FILLER                   PIC X(15).
