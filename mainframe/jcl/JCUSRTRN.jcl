//JCUSRTRN JOB (WCL),'CUS DAILY LOC RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCUSRTRN - DAILY CUSTODY LOCATION AND RESERVE REPORT (CUSR8100):   *
//*            EVERY LOCATION HOLDING WITH ITS GOOD-CONTROL FLAG,      *
//*            TOTALS BY LOCATION, THE LATEST RESERVE COMPUTATION.     *
//* SCHEDULE : DAILY 22:46 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCUSZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PCUSRTRN
