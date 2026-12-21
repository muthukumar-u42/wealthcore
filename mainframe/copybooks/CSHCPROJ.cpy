      *================================================================*
      * CSHCPROJ - TRADE-DATE CASH PROJECTION (CSHB2100) LRECL 200.    *
      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.
      * LICENSED UNDER THE APACHE LICENSE, VERSION 2.0. SYNTHETIC DATA.
      *----------------------------------------------------------------*
      * ONE RECORD PER CASH BALANCE ACCOUNT, SORTED BY STATUS (SHORT,  *
      * PEND, OK), CLIENT, ACCOUNT -> WCL.CSH.JCSHPROJ.PROJ(+1).       *
      * PJ-SETTLED-NET = CASH + SWEEP - MARGIN DEBIT.*
      * PJ-PROJ-TD     = SETTLED NET + PENDING SELLS - PENDING BUYS
      *                  (BOOKED CLIENT TRADES WITH NO CASH MOVE YET). *
      * PJ-AVAILABLE   = CASH (IF CREDIT) + SWEEP - PENDING DEBIT      *
      *                  (CSH-BR-001; UNSETTLED SALE PROCEEDS ARE NOT  *
      *                  WITHDRAWABLE).                                *
      * PJ-STATUS: SHORT (PROJECTED TD CASH < 0), PEND (OPEN TRADES OR *
      *            SCHEDULED ACH DEPOSITS), OK.                        *
      *================================================================*
       01  CSH-PROJ-REC.
           05  PJ-ACCOUNT-NO            PIC X(10).
           05  PJ-BUS-DATE              PIC 9(8).
           05  PJ-CLIENT-ID             PIC X(10).
           05  PJ-ACCT-TYPE             PIC X(2).
           05  PJ-ACCT-STATUS           PIC X(8).
           05  PJ-CASH-BAL              PIC S9(13)V99   COMP-3.
           05  PJ-SWEEP-BAL             PIC S9(13)V99   COMP-3.
           05  PJ-MARGIN-DEBIT          PIC S9(13)V99   COMP-3.
           05  PJ-SETTLED-NET           PIC S9(13)V99   COMP-3.
           05  PJ-PEND-BUY              PIC S9(13)V99   COMP-3.
           05  PJ-PEND-SELL             PIC S9(13)V99   COMP-3.
           05  PJ-ACH-SCHED             PIC S9(13)V99   COMP-3.
           05  PJ-PROJ-TD               PIC S9(13)V99   COMP-3.
           05  PJ-AVAILABLE             PIC S9(13)V99   COMP-3.
           05  PJ-BUY-CNT               PIC 9(5).
           05  PJ-SELL-CNT              PIC 9(5).
           05  PJ-NEXT-SETTLE           PIC 9(8).
           05  PJ-STATUS                PIC X(5).
           05  PJ-RUN-ID                PIC X(16).
           05  FILLER                   PIC X(51).
