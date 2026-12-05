      *================================================================*
      * GLXCPSTD - POSTED-INPUT CONTROL KSDS WCx.GLX.POSTED.KSDS LRECL 80*
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *================================================================*
      *    ONE ROW PER POSTING-REQUEST FILE SEGMENT (PRODUCER RUN ID +  *
      *    FILE ID) ALREADY POSTED, SO A SEGMENT IS NEVER POSTED TWICE  *
      *    (GLX-BR-013 / BO-CR-06 IDEMPOTENT POSTING).                  *
       01  GLX-POSTED-REC.
           05  PD-KEY.
               10  PD-SOURCE-RUN-ID     PIC X(16).
               10  PD-FILE-ID           PIC X(8).
           05  PD-BATCH-ID              PIC X(16).
           05  PD-POST-DATE             PIC 9(8).
           05  PD-REQ-COUNT             PIC 9(9).
           05  FILLER                   PIC X(23).
