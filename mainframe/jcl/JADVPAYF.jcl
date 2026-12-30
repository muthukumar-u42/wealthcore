//JADVPAYF JOB (WCL),'ADV PAYROLL FILE',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVPAYF - PAYOUT FILE TO PAYROLL (ADVB7100) FROM THE STORED      *
//*            PAYOUT OF THE PRIOR COMPENSATION MONTH                  *
//*            -> WCL.ADV.JADVPAYF.PAYFILE(+1)                         *
//* SCHEDULE : DAILY 20:06 ET, AFTER JADVPAYC.                         *
//* RESTART  : FROM THE TOP (THE STORED PAYOUT IS NOT UPDATED).        *
//*--------------------------------------------------------------------*
//PAYF     EXEC PADVPAYF
