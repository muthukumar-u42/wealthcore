//JCSHRTRN JOB (WCL),'CSH DAILY TRANS RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHRTRN - DAILY CASH TRANSACTION REPORT (CSHR8100): EVERY CASH    *
//*            MOVEMENT VALUED TODAY BY ACCOUNT, TOTALS BY TYPE,       *
//*            CLOSING LEDGER.                                         *
//* SCHEDULE : DAILY 22:10 ET AFTER THE CSH EOD JOBS (JCSHACCR).       *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCSHZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PCSHRTRN
