//JREFRTRN JOB (WCL),'REF DAILY TRANS RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JREFRTRN - DAILY REFERENCE DATA TRANSACTION REPORT (REFR8100):     *
//*            EVERY PRICE OF THE DAY WITH ITS STATUS, TOTALS BY       *
//*            STATUS / SOURCE, SECURITY MASTER MAINTENANCE APPLIED.   *
//* SCHEDULE : DAILY 22:00 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JREFZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PREFRTRN
