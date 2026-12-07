//JCUSRDEC JOB (WCL),'CUS DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCUSRDEC - DAILY CUSTODY DECISION REPORT (CUSR8200): POSSESSION    *
//*            AND CONTROL DEFICITS / EXCESSES, STOCK-RECORD BALANCE   *
//*            PROOF BY SECURITY, RESERVE DEPOSIT / WITHDRAWAL         *
//*            DECISION, EVERY CUS REJECT, SUMMARY.                    *
//* SCHEDULE : DAILY 22:48 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCUSZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PCUSRDEC
