      *================================================================*
      * WCFILHDR - FILE HEADER / TRAILER OVERLAY (FIRST 160 BYTES)     *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      * EVERY INTERFACE FILE STARTS WITH 'HD' AND ENDS WITH 'TL'.      *
      * CONSUMERS CHECK COUNT + HASH; MISMATCH = ABEND U0100 (WC-TRC-002)
      *================================================================*
      * THE SIGNIFICANT PART IS 116 BYTES; FILES WITH LRECL < 160 CARRY
      * THE HEADER/TRAILER TRUNCATED (TRAILING FILLER DROPPED).
       01  WC-FILHDR-REC.
           05  FH-REC-TYPE              PIC X(2).
               88  FH-IS-HEADER             VALUE 'HD'.
               88  FH-IS-TRAILER            VALUE 'TL'.
           05  FH-FILE-ID               PIC X(8).
           05  FH-BUS-DATE              PIC 9(8).
           05  FH-RUN-ID                PIC X(16).
           05  FH-PRODUCER-JOB          PIC X(8).
           05  FH-LAYOUT-VER            PIC 9(3).
           05  FH-REC-COUNT             PIC 9(9).
           05  FH-HASH-TOTAL            PIC S9(15)V99
                                        SIGN LEADING SEPARATE.
           05  FH-KEY-HASH              PIC 9(18).
           05  FH-CREATE-TS             PIC X(26).
           05  FILLER                   PIC X(44).
