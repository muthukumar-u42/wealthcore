//JRECRDEC JOB (WCL),'REC DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRECRDEC - DAILY RECONCILIATION DECISION REPORT (RECR8200): BREAKS *
//*            RAISED AND RESOLVED TODAY, OPEN BREAKS WITH AGE AND     *
//*            ESCALATION, EVERY REC REJECT, SUMMARY BY CATEGORY.      *
//* SCHEDULE : DAILY 22:36 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JRECZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PRECRDEC
