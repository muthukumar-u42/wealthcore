//JFEEIRAF JOB (WCL),'FEE IRA CUSTODIAL',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEIRAF - IRA CUSTODIAL FEE (FEEB4100, FEE-BR-050) ON THE LAST   *
//*            BUSINESS DAY OF THE YEAR, UNCOLLECTED FEES RETRIED     *
//*            DAILY -> WCL.FEE.JFEEIRAF.IRACFEE(+1),                  *
//*            AFEE CASH MOVEMENTS WCL.CSH.JFEEIRAF.MOVES(+1),         *
//*            LEDGER WCL.FEE.ACCTFEE.KSDS                             *
//* SCHEDULE : DAILY 06:38 ET, AFTER FEEFREF AND BEFORE THE CASH      *
//*            POSTINGS OF THE DAY.                                    *
//* RESTART  : FROM THE TOP (CHARGED / WAIVED FEES ARE NOT REPEATED).  *
//*--------------------------------------------------------------------*
//IRAF     EXEC PFEEIRAF
