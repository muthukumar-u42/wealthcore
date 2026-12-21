//JFEECOLL JOB (WCL),'FEE COLLECTION',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEECOLL - FEE DEBIT (FEEB3100, FEE-BR-040) OF INVOICES ISSUED     *
//*            BEFORE TODAY -> WCL.FEE.JFEECOLL.COLLECT(+1),           *
//*            AFEE CASH MOVEMENTS WCL.CSH.JFEECOLL.MOVES(+1)          *
//* SCHEDULE : DAILY 20:03 ET, BEFORE THE CASH POSTINGS OF THE DAY,    *
//*            SO THE CASH REPORTS AND THE PRT VALUATION SEE THE FEE.  *
//* RESTART  : FROM THE TOP (PAID INVOICES ARE NOT DEBITED AGAIN).     *
//*--------------------------------------------------------------------*
//COLL     EXEC PFEECOLL
