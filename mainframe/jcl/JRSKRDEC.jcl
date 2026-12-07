//JRSKRDEC JOB (WCL),'RSK DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRSKRDEC - DAILY MARGIN DECISION REPORT (RSKR8200): HOUSE          *
//*            REQUIREMENT DECISIONS, ACCOUNTS IN CALL / LIQUIDATION / *
//*            UNSECURED DEBIT, EVERY RSK REJECT, SUMMARY.             *
//* SCHEDULE : DAILY 22:58 ET AFTER THE EOD CLOSE (JRECLIFE, JRSKMRGN).*
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JRSKZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PRSKRDEC
