//JRPTNOTC JOB (WCL),'RPT MARGIN NOTICES',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRPTNOTC - MARGIN CALL NOTICES FOR CALLS ISSUED TODAY AND          *
//*            LIQUIDATION NOTICES FOR CALLS UNMET PAST DUE (RPTR6100).*
//*            EVERY NOTICE IS INDEXED IN WCL.RPT.DOCINDX.KSDS WITH    *
//*            ITS RETENTION CLASS (RPT-BR-061).                       *
//* SCHEDULE : DAILY 22:05 ET AFTER JRSKCALL.                          *
//* RESTART  : FROM THE TOP (INDEXED NOTICES ARE NOT REPEATED).        *
//* BACKUP   : JRPTZDIX, JRPTZNTC (BACKUP-DAILY).                      *
//*--------------------------------------------------------------------*
//NOTC     EXEC PRPTNOTC
