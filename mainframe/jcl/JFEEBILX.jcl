//JFEEBILX JOB (WCL),'FEE BILLING EXTR RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEBILX - BILLING EXTRACT TO RPT (FEEB7200) OF THE INVOICES       *
//*            ISSUED TODAY WITH THEIR BILLING DETAIL                  *
//*            -> WCL.FEE.JFEEBILX.BILLEXTR(+1)                        *
//* SCHEDULE : DAILY 21:41 ET, AFTER THE INVOICE EXTRACT AND THE      *
//*            INACTIVITY FEE CONTROL.                                 *
//* RESTART  : FROM THE TOP (READ-ONLY ON INVOICES, DETAIL, ACCOUNTS). *
//*--------------------------------------------------------------------*
//BILX     EXEC PFEEBILX
