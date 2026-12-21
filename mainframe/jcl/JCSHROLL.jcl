//JCSHROLL JOB (WCL),'CSH BALANCE ROLL',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHROLL - CASH BALANCE ROLL (CSHB2300)                            *
//*            -> WCL.CSH.CASHHIST.ESDS (ONE RECORD PER ACCOUNT/DAY)   *
//*            -> WCL.CSH.JCSHROLL.ROLLIST(+1)                         *
//* SCHEDULE : DAILY 22:09 ET, AFTER THE CASH EXTRACT JCSHXTRC AND     *
//*            BEFORE THE CSH DAILY REPORTS.                           *
//* RESTART  : FROM THE TOP (A RERUN ON THE SAME DATE DOES NOT APPEND  *
//*            THE HISTORY AGAIN). RC 4 = ROLL BREAK OR REJECT.        *
//*--------------------------------------------------------------------*
//ROLL     EXEC PCSHROLL
