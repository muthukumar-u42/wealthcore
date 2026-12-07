//JTRDRDEC JOB (WCL),'TRD DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JTRDRDEC - DAILY TRADE DECISION REPORT (TRDR8200): CANCELS         *
//*            APPROVED TODAY, COMMISSION WAIVERS / DISCOUNTS, EVERY   *
//*            TRD REJECT (PART-FILL REMAINDER, EXPIRY, MARKUP), AND   *
//*            A DECISION SUMMARY.                                     *
//* SCHEDULE : DAILY 22:20 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JTRDZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PTRDRDEC
