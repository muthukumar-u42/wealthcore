      *================================================================*
      * CLICCIPX - CIP EXTRACT TO RPT WCL.CLI.JCLICIPE.CIPEXT LRECL 300 *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * WRITTEN BY CLIB5200 (JCLICIPE), SORTED BY CLISCIPX ON BRANCH,  *
      * NOTICE PRIORITY, CLIENT. ONE RECORD PER CLIENT ON CLIMAST WITH *
      * THE CIP STATE (CLI-BR-020), THE 30-DAY DEADLINE AND THE        *
      * CLIENT'S ACCOUNTS, FOR RPT CIP NOTICES AND THE CIP REPORT.     *
      * CX-NOTICE: NONE (VERIFIED) / PEND / DOCREQ / OVERDUE / REJECT  *
      *            / CLOSED                                            *
      *================================================================*
       01  CLI-CIP-EXTRACT-REC.
           05  CX-CLIENT-ID             PIC X(10).
           05  CX-CLIENT-TYPE           PIC X(4).
           05  CX-CLIENT-STATUS         PIC X(8).
           05  CX-LAST-NAME             PIC X(30).
           05  CX-FIRST-NAME            PIC X(30).
           05  CX-ADDR-STATE            PIC X(2).
           05  CX-RESIDENCE             PIC X(2).
           05  CX-CIP-STATUS            PIC X(4).
           05  CX-CIP-SCORE             PIC 9(3).
           05  CX-SCORE-CALC            PIC 9(3).
           05  CX-NAME-MATCH            PIC X(1).
           05  CX-DOB-MATCH             PIC X(1).
           05  CX-ADDR-MATCH            PIC X(1).
           05  CX-TIN-VALID             PIC X(1).
           05  CX-CIP-START-DATE        PIC 9(8).
           05  CX-CIP-DATE              PIC 9(8).
           05  CX-DEADLINE              PIC 9(8).
           05  CX-DAYS-ELAPSED          PIC 9(4).
           05  CX-DAYS-LEFT             PIC 9(4).
           05  CX-NOTICE                PIC X(8).
           05  CX-NOTICE-PRIO           PIC 9(1).
           05  CX-ACCT-COUNT            PIC 9(3).
           05  CX-ACCT-PENDING          PIC 9(3).
           05  CX-ACCT-OPEN             PIC 9(3).
           05  CX-ACCT-CLOSING          PIC 9(3).
           05  CX-ACCT-CLOSED           PIC 9(3).
           05  CX-RST-CIP-COUNT         PIC 9(3).
           05  CX-BRANCH                PIC X(6).
           05  CX-ADVISOR               PIC X(8).
           05  CX-RISK-RATING           PIC X(4).
           05  CX-WATCH-STATUS          PIC X(2).
           05  CX-BUS-DATE              PIC 9(8).
           05  CX-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(97).
