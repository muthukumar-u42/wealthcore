      *================================================================*
      * DFHBMSCA - BMS FIELD ATTRIBUTE CONSTANTS (WC-CICSSIM)          *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * 3270 ATTRIBUTE BYTES (ASCII EQUIVALENTS OF THE IBM VALUES).    *
      * THE DRIVER DECODES: PROTECTED = - / 0 1 Y Z % _ 8 9 @ ' = "    *
      * (PLUS ASKIP); BRIGHT = H I Y Z 8 9; DARK = < ( % @ ' "; MDT =  *
      * A B I J Z 1 9 ( _ / ".                                        *
      *================================================================*
       01  DFHBMSCA.
           05  DFHBMUNP                 PIC X  VALUE ' '.
           05  DFHBMUNN                 PIC X  VALUE '&'.
           05  DFHBMFSE                 PIC X  VALUE 'A'.
           05  DFHBMBRY                 PIC X  VALUE 'H'.
           05  DFHUNIMD                 PIC X  VALUE 'I'.
           05  DFHBMDAR                 PIC X  VALUE '<'.
           05  DFHBMPRO                 PIC X  VALUE '-'.
           05  DFHBMPRF                 PIC X  VALUE '/'.
           05  DFHBMASK                 PIC X  VALUE '0'.
           05  DFHBMASB                 PIC X  VALUE '8'.
           05  DFHPROTI                 PIC X  VALUE 'Y'.
           05  DFHBMEOF                 PIC X  VALUE X'80'.
