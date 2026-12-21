//JCSHPROJ JOB (WCL),'CSH TD CASH PROJ',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHPROJ - TRADE-DATE CASH PROJECTION (CSHB2100)                   *
//*            -> WCL.CSH.JCSHPROJ.PROJ(+1)                            *
//*            -> WCL.CSH.JCSHPROJ.PENDTRD(+1)                         *
//* SCHEDULE : DAILY 20:26 ET, AFTER THE CSH INTEREST ACCRUALS AND     *
//*            THE ACH BATCH (SRS: TD PROJECTION AFTER BOOKING).       *
//* RESTART  : FROM THE TOP (PENDING BUCKETS ARE RECOMPUTED).          *
//*            RC 4 = SHORT PROJECTION, LATE SETTLEMENT OR REJECT.     *
//*--------------------------------------------------------------------*
//PROJ     EXEC PCSHPROJ
