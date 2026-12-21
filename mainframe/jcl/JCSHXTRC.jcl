//JCSHXTRC JOB (WCL),'CSH CASH EXTRACT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHXTRC - CASH EXTRACT TO REC / RPT / RSK (CSHB7100)              *
//*            -> WCL.CSH.JCSHXTRC.CASHOUT(+1) ONE RECORD PER ACCOUNT  *
//* SCHEDULE : DAILY AFTER THE CSH EOD CHAIN AND THE PRIOR-DAY         *
//*            EXTRACT IS NOT BEING WRITTEN; BEFORE CSH REPORTS.      *
//* RESTART  : FROM THE TOP (READ ONLY ON THE MASTERS).                *
//*            RC 4 = CASH NET BREAK OR REJECT (SEE REJECTS).          *
//*--------------------------------------------------------------------*
//XTRC     EXEC PCSHXTRC
