//JRECRTRN JOB (WCL),'REC DAILY MATCH RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRECRTRN - DAILY RECONCILIATION MATCHING REPORT (RECR8100): EVERY  *
//*            ITEM MATCHED TODAY BY RECON / GROUP / PASS, TOTALS PER  *
//*            RECON AND PASS WITH SIDE A / SIDE B AMOUNTS.            *
//* SCHEDULE : DAILY 22:34 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JRECZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PRECRTRN
