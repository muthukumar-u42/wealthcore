//JCPARDEC JOB (WCL),'CPA DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCPARDEC - DAILY CORPORATE-ACTION DECISION REPORT (CPAR8200):      *
//*            EVENT CONFIRMATION DECISIONS, WITHHOLDING DECISIONS,    *
//*            OVERDUE DISTRIBUTIONS, EVERY CPA REJECT, SUMMARY.       *
//* SCHEDULE : DAILY 22:52 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCPAZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PCPARDEC
