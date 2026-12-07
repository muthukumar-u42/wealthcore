//JTRDRTRN JOB (WCL),'TRD DAILY BLOTTER',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JTRDRTRN - DAILY TRADE TRANSACTION REPORT (TRDR8100): EVERY TRADE  *
//*            DATED TODAY (CANCEL RECORDS NEGATED) WITH PRINCIPAL,    *
//*            COMMISSION, FEES, NET AND EOD STATUS; TOTALS BY SIDE    *
//*            AND ASSET CLASS.                                        *
//* SCHEDULE : DAILY 22:18 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JTRDZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PTRDRTRN
