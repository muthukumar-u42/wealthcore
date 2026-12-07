//JADVRDEC JOB (WCL),'ADV DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVRDEC - DAILY ADVISOR COMPENSATION DECISION REPORT (ADVR8200):  *
//*            CLAWBACKS (SAME / CROSS PERIOD), TRADES WITHOUT CREDIT, *
//*            PAYOUT ADJUSTMENTS, FORGIVABLE NOTES, EVERY ADV REJECT, *
//*            SUMMARY.                                                *
//* SCHEDULE : DAILY 22:44 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JADVZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PADVRDEC
