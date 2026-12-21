//JCSHWDLM JOB (WCL),'CSH WITHDRAWAL LIMITS',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHWDLM - WITHDRAWAL LIMIT CHECKS (CSHB5500)                      *
//*            -> WCL.CSH.JCSHWDLM.WDLREV(+1) REVIEW PER ACCOUNT       *
//* SCHEDULE : DAILY AFTER RSK-EOD MARGIN (JRSKMRGN), BEFORE THE CSH   *
//*            DAILY REPORTS.                                          *
//* RESTART  : FROM THE TOP (READ ONLY ON THE MASTERS).                *
//*            RC 4 = AT LEAST ONE WITHDRAWAL EXCEPTION (SEE REJECTS). *
//*--------------------------------------------------------------------*
//WDLM     EXEC PCSHWDLM
