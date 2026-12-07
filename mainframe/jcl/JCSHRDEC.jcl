//JCSHRDEC JOB (WCL),'CSH DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHRDEC - DAILY CASH DECISION REPORT (CSHR8200): JOURNAL          *
//*            APPROVALS / REJECTIONS, ACH ACCEPTS / HOLDS / RETURNS,  *
//*            EVERY CSH REJECT AND EXCEPTION OF THE DAY, SUMMARY.     *
//* SCHEDULE : DAILY 22:12 ET AFTER THE CSH EOD JOBS (JCSHACCR).       *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCSHZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PCSHRDEC
