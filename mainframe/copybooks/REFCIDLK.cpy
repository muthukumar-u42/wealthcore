      *================================================================*
      * REFCIDLK - CALL INTERFACE FOR REFU0150 (IDENTIFIER CHECKS)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ID-FUNCTION CUSP: CHECK DIGIT OF ID-VALUE(1:8); ID-VALID Y WHEN*
      *              ID-VALUE(9:1) MATCHES (REF-BR-001)                *
      *             ISIN: CHECK DIGIT OF ID-VALUE(1:11); ID-VALID Y    *
      *              WHEN ID-VALUE(12:1) MATCHES (REF-BR-002, LUHN)    *
      *================================================================*
       01  REF-ID-PARMS.
           05  ID-FUNCTION              PIC X(4).
           05  ID-VALUE                 PIC X(12).
           05  ID-CHECK-DIGIT           PIC 9(1).
           05  ID-VALID                 PIC X(1).
           05  ID-RESULT                PIC X(2).
               88  ID-OK                    VALUE '00'.
               88  ID-BAD-CHAR              VALUE '12'.
               88  ID-BAD-FUNCTION          VALUE '16'.
