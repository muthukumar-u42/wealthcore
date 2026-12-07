//JORDRTRN JOB (WCL),'ORD DAILY BLOTTER',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JORDRTRN - DAILY ORDER TRANSACTION REPORT (ORDR8100): EVERY ORDER  *
//*            ENTERED TODAY WITH ITS END-OF-DAY STAGE / STATUS,       *
//*            TOTALS BY SIDE, CHANNEL, ASSET CLASS AND STATUS.        *
//* SCHEDULE : DAILY 22:14 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JORDZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PORDRTRN
