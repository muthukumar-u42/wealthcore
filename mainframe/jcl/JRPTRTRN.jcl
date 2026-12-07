//JRPTRTRN JOB (WCL),'RPT DAILY DOC RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRPTRTRN - DAILY DOCUMENT PUBLICATION REPORT (RPTR8100): EVERY     *
//*            DOCUMENT INDEXED TODAY, TOTALS BY TYPE AND DELIVERY.    *
//* SCHEDULE : DAILY 22:59 ET AFTER THE EOD CLOSE (JRECLIFE, JRPTNOTC).*
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JRPTZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PRPTRTRN
