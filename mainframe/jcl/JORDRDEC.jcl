//JORDRDEC JOB (WCL),'ORD DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JORDRDEC - DAILY ORDER DECISION REPORT (ORDR8200): SUITABILITY     *
//*            WARNINGS, OVERRIDES (APPROVER), REJECTIONS, AML REVIEW  *
//*            / BLOCKS ON TODAY'S ORDERS, EVERY ORD REJECT, SUMMARY.  *
//* SCHEDULE : DAILY 22:16 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JORDZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PORDRDEC
