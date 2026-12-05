      *================================================================*
      * WCSTMLNK - LINKAGE FOR WCSU0010 TRADE-RECORD STAGE STAMP        *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * RULES: CTR-BR-001 UPD-SEQ, CTR-BR-002 AUDIT WRAP AT 12,        *
      *        CTR-BR-003 STATUS TRANSITION TABLE (VOLUME 01 SEC 4)    *
      *================================================================*
       01  WC-STAMP-PARMS.
           05  SP-STAGE                 PIC X(3).
           05  SP-NEW-STATUS            PIC X(2).
           05  SP-JOB                   PIC X(8).
           05  SP-PROGRAM               PIC X(8).
           05  SP-RUN-ID                PIC X(16).
           05  SP-BUS-DATE              PIC 9(8).
           05  SP-TIMESTAMP             PIC X(26).
           05  SP-CTL-COUNT             PIC S9(9) COMP.
           05  SP-CTL-AMOUNT            PIC S9(15)V99 COMP-3.
           05  SP-CHECK-ONLY            PIC X(1).
           05  SP-RESULT                PIC X(2).
               88  SP-OK                    VALUE '00'.
               88  SP-BAD-TRANSITION        VALUE '03'.
           05  SP-HIST-OUT              PIC X(1).
               88  SP-HIST-WRITTEN          VALUE 'Y'.
           05  SP-HIST-STAMP            PIC X(84).
