      *================================================================*
      * CUSCVAUL - VAULT INVENTORY  WCL.CUS.VAULT.KSDS LRECL 80        *
      *            KEY VT-KEY (20)                                     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE VAULT COUNT PER SECURITY PER BUSINESS DATE. VT-QTY IS THE  *
      * COUNTED VAULT QUANTITY. VT-LOC-QTY IS THE SUM OF LOCATION VLT  *
      * FOR THAT SECURITY. VT-STATUS IS BALANCED OR BREAK.             *
      * THE INPUT FILE vault.dat USES THE SAME LAYOUT.                 *
      *================================================================*
       01  CUS-VAULT-REC.
           05  VT-KEY.
               10  VT-BUS-DATE          PIC 9(8).
               10  VT-SECURITY-ID       PIC X(12).
           05  VT-QTY                   PIC S9(13)V9(4) COMP-3.
           05  VT-LOC-QTY               PIC S9(13)V9(4) COMP-3.
           05  VT-STATUS                PIC X(8).
           05  VT-LOCATION              PIC X(4).
           05  FILLER                   PIC X(30).
