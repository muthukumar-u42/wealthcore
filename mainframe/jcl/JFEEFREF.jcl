//JFEEFREF JOB (WCL),'FEE REFUNDS',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEFREF - FEE REFUNDS (FEEB3300, FEE-BR-031): OPEN REFUND /       *
//*            CREDIT INVOICES ISSUED BEFORE TODAY CREDITED TO THE     *
//*            ACCOUNT -> WCL.FEE.JFEEFREF.REFUND(+1),                 *
//*            AFEE CASH MOVEMENTS WCL.CSH.JFEEFREF.MOVES(+1)          *
//* SCHEDULE : DAILY 06:37 ET, AFTER FEEPARY AND BEFORE THE CASH      *
//*            POSTINGS OF THE DAY.                                    *
//* RESTART  : FROM THE TOP (CREDITED REFUNDS ARE NOT PAID AGAIN).     *
//*--------------------------------------------------------------------*
//FREF     EXEC PFEEFREF
