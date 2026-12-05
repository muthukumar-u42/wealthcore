      *================================================================*
      * ORDCSP01 - ORDSP001 PARAMETER LIST (PARAMETER STYLE GENERAL)    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
      *    ONE 01 PER SQL PARAMETER, IN DECLARATION ORDER. MONEY AND    *
      *    QUANTITY ARE DISPLAY NUMERIC SO THE BRIDGE CAN MARSHAL TEXT. *
       01  P-REQUEST-ID                 PIC X(36).
       01  P-ACCOUNT-NO                 PIC X(10).
       01  P-SIDE                       PIC X(2).
       01  P-SECURITY-ID                PIC X(12).
       01  P-QTY                        PIC S9(13)V9(4)
                                        SIGN LEADING SEPARATE.
       01  P-ORDER-TYPE                 PIC X(2).
       01  P-LIMIT-PX                   PIC S9(9)V9(6)
                                        SIGN LEADING SEPARATE.
       01  P-TIF                        PIC X(3).
       01  P-SOLICITED                  PIC X(1).
       01  P-ENTERED-BY                 PIC X(8).
       01  P-CHANNEL                    PIC X(2).
       01  P-ORDER-ID                   PIC X(16).
       01  P-RESULT-CODE                PIC X(4).
       01  P-RESULT-MSG                 PIC X(200).
