//JFEEPROR JOB (WCL),'FEE TERM REFUNDS',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEPROR - PRORATION: TERMINATION REFUNDS (FEEB2400, FEE-BR-031)   *
//*            -> REFUND INVOICES, WCL.FEE.JFEEPROR.PRORATE(+1)        *
//* SCHEDULE : DAILY 21:25 ET, AFTER THE CLI CLOSURE RUN.              *
//* RESTART  : FROM THE TOP (REFUNDS ALREADY ISSUED ARE NOT REPEATED). *
//*--------------------------------------------------------------------*
//PROR     EXEC PFEEPROR
