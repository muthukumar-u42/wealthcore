//JFEEPAYR JOB (WCL),'FEE PAYING ACCT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEPAYR - THIRD-PARTY PAYING ACCOUNT (FEEB3200, FEE-BR-040 (2),   *
//*            FEE-BR-041) FOR FEES JFEECOLL LEFT UNCOLLECTED          *
//*            -> WCL.FEE.JFEEPAYR.PAYRES(+1),                         *
//*            AFEE CASH MOVEMENTS WCL.CSH.JFEEPAYR.MOVES(+1)          *
//* SCHEDULE : DAILY 06:36 ET, RIGHT AFTER FEECOLL AND BEFORE THE     *
//*            CASH POSTINGS OF THE DAY.                               *
//* RESTART  : FROM THE TOP (PAID INVOICES ARE NOT DEBITED AGAIN).     *
//*--------------------------------------------------------------------*
//PAYR     EXEC PFEEPAYR
