//JREFRDEC JOB (WCL),'REF DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JREFRDEC - DAILY REFERENCE DATA DECISION REPORT (REFR8200): PRICE  *
//*            EXCEPTIONS AND THE DECISION TAKEN, MANUAL OVERRIDES,    *
//*            PRICES HELD FOR REVIEW, EVERY REF REJECT OF THE DAY.    *
//* SCHEDULE : DAILY 22:02 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JREFZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PREFRDEC
