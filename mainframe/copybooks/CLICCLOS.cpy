      *================================================================*
      * CLICCLOS - ACCOUNT CLOSURE RECORD (CLIB3200 -> CLOSURE LETTERS)*
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * LRECL 200. ONE RECORD PER ACCOUNT MOVED CLOSING -> CLOSED.     *
      * SORTED BY BRANCH / ADVISOR / ACCOUNT (CLISCLOS) INTO THE       *
      * CLOSURE-LETTER FEED WCL.CLI.JCLICLOS.CLOSLTR FOR RPT.          *
      *  1 ACCOUNT  11 CLIENT  21 BRANCH  27 ADVISOR  35 TYPE          *
      *================================================================*
       01  CLI-CLOSURE-REC.
           05  CL-ACCOUNT-NO            PIC X(10).
           05  CL-CLIENT-ID             PIC X(10).
           05  CL-BRANCH                PIC X(6).
           05  CL-PRIMARY-ADV           PIC X(8).
           05  CL-ACCT-TYPE             PIC X(2).
           05  CL-REGISTRATION          PIC X(6).
           05  CL-RES-STATE             PIC X(2).
           05  CL-EDELIVERY             PIC X(1).
           05  CL-OPEN-DATE             PIC 9(8).
           05  CL-CLOSING-DATE          PIC 9(8).
           05  CL-CLOSED-DATE           PIC 9(8).
           05  CL-DAYS-CLOSING          PIC 9(4).
           05  CL-LAST-ACTIVITY         PIC 9(8).
           05  CL-LETTER-TYPE           PIC X(4).
               88  CL-LETTER-CLOSED         VALUE 'CLSD'.
           05  CL-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(99).
