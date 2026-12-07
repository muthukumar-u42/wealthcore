//JFEERDEC JOB (WCL),'FEE DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEERDEC - DAILY FEE DECISION REPORT (FEER8200): DISCOUNT / WAIVER *
//*            APPROVALS AND REJECTIONS, PENDING REQUESTS, BILLING     *
//*            MINIMUM / CAP / PRORATION OVERRIDES, EVERY FEE REJECT,  *
//*            SUMMARY.                                                *
//* SCHEDULE : DAILY 22:40 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JFEEZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PFEERDEC
