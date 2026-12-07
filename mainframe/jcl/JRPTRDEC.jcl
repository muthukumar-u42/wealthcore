//JRPTRDEC JOB (WCL),'RPT DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRPTRDEC - DAILY DOCUMENT DECISION REPORT (RPTR8200): HELD         *
//*            NOTICES, RETENTION DECISIONS (COLD TIER / DELETE /      *
//*            LEGAL HOLD), EVERY RPT REJECT, SUMMARY.                 *
//* SCHEDULE : DAILY 22:59 ET AFTER THE EOD CLOSE (JRECLIFE, JRPTNOTC).*
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JRPTZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PRPTRDEC
