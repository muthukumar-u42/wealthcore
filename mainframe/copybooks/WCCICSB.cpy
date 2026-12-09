      *================================================================*
      * WCCICSB - EXEC CICS REQUEST BLOCK (WC-CICSSIM TRANSLATOR)      *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * CICSTRAN.PY TURNS EVERY EXEC CICS ... END-EXEC INTO MOVES TO   *
      * THIS BLOCK AND CALL 'WCCICS' USING WCCICS-BLOCK DFHEIBLK       *
      * <DATA AREA>. LAYOUT IS FIXED: THE DRIVER READS IT BY OFFSET.   *
      *  0 FUNC 8  8 MAP 8  16 MAPSET 8  24 PROGRAM 8  32 TRANSID 4    *
      * 36 OPTS 16  52 LENGTH 4  56 RESP 4  60 RESP2 4  64 ITEM 2      *
      * 66 QNAME 16  82 AUX 32                                         *
      *================================================================*
       01  WCCICS-BLOCK.
           05  WCB-FUNC                 PIC X(8).
           05  WCB-MAP                  PIC X(8).
           05  WCB-MAPSET               PIC X(8).
           05  WCB-PROGRAM              PIC X(8).
           05  WCB-TRANSID              PIC X(4).
           05  WCB-OPTS                 PIC X(16).
           05  WCB-LENGTH               PIC S9(8)  COMP.
           05  WCB-RESP                 PIC S9(8)  COMP.
           05  WCB-RESP2                PIC S9(8)  COMP.
           05  WCB-ITEM                 PIC S9(4)  COMP.
           05  WCB-QNAME                PIC X(16).
           05  WCB-AUX                  PIC X(32).
       01  WCCICS-NULL                  PIC X(1)   VALUE SPACE.
       01  WCCICS-SAVE-CALEN            PIC S9(4)  COMP.
       COPY DFHAID.
       COPY DFHBMSCA.
