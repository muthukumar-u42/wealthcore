//JADVRECV JOB (WCL),'ADV RECEIVABLE',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVRECV - ADVISOR RECEIVABLE (ADVB4200): RECOVERY OF STORED       *
//*            PAYOUT RECEIVABLES OVER AT MOST 3 MONTHS                *
//*            -> WCL.ADV.JADVRECV.RECEIV(+1)                          *
//* SCHEDULE : DAILY 20:09 ET, AFTER DEFERRAL AND VESTING (JADVDEFC).  *
//* RESTART  : FROM THE TOP (THE STORED PAYOUT IS NOT UPDATED).        *
//*--------------------------------------------------------------------*
//RECV     EXEC PADVRECV
