//JPRTRDEC JOB (WCL),'PRT DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JPRTRDEC - DAILY PORTFOLIO DECISION REPORT (PRTR8200): PRICE       *
//*            DECISIONS, PERFORMANCE DECISIONS, DRIFT DECISIONS PER   *
//*            MODELLED ACCOUNT, EVERY PRT REJECT, SUMMARY.            *
//* SCHEDULE : DAILY 22:56 ET AFTER THE EOD CLOSE (JRECLIFE, JPRTDRFT).*
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JPRTZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PPRTRDEC
