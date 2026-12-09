      *================================================================*
      * DFHEIBLK - EXEC INTERFACE BLOCK (WC-CICSSIM)                   *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * SAME FIELD ORDER AND PICTURES AS THE IBM EIB (BIG-ENDIAN COMP).*
      * THE CICSSIM DRIVER FILLS IT BEFORE EVERY TASK; WCCICS SETS     *
      * EIBRESP / EIBRESP2 / EIBFN AFTER EVERY EXEC CICS COMMAND.      *
      * BYTE OFFSETS USED BY THE DRIVER ARE IN RUNTIME/CICSSIM.        *
      *================================================================*
       01  DFHEIBLK.
           05  EIBTIME                  PIC S9(7)  COMP-3.
           05  EIBDATE                  PIC S9(7)  COMP-3.
           05  EIBTRNID                 PIC X(4).
           05  EIBTASKN                 PIC S9(7)  COMP-3.
           05  EIBTRMID                 PIC X(4).
           05  DFHEIGDI                 PIC S9(4)  COMP.
           05  EIBCPOSN                 PIC S9(4)  COMP.
           05  EIBCALEN                 PIC S9(4)  COMP.
           05  EIBAID                   PIC X(1).
           05  EIBFN                    PIC X(2).
           05  EIBRCODE                 PIC X(6).
           05  EIBDS                    PIC X(8).
           05  EIBREQID                 PIC X(8).
           05  EIBRSRCE                 PIC X(8).
           05  EIBRESP                  PIC S9(8)  COMP.
           05  EIBRESP2                 PIC S9(8)  COMP.
           05  EIBUSRID                 PIC X(8).
