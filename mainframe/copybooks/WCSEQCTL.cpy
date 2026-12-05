      *================================================================*
      * WCSEQCTL - SEQUENCE CONTROL  KSDS WCx.WC.SEQCTL.KSDS  LRECL 80 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
       01  WC-SEQCTL-REC.
           05  SQ-KEY.
               10  SQ-APP               PIC X(3).
               10  SQ-NAME              PIC X(8).
           05  SQ-NEXT                  PIC 9(9).
           05  SQ-LAST-DATE             PIC 9(8).
           05  SQ-RESET-RULE            PIC X(1).
           05  FILLER                   PIC X(51).
