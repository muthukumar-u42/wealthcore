//JFEEPAPR JOB (WCL),'FEE PAPER STMT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEPAPR - PAPER STATEMENT FEE (FEEB4300, FEE-BR-050) 2.00 ON THE *
//*            LAST BUSINESS DAY OF THE MONTH WITHOUT E-DELIVERY,     *
//*            UNCOLLECTED FEES OF EARLIER MONTHS RETRIED DAILY       *
//*            -> WCL.FEE.JFEEPAPR.PAPRFEE(+1),                        *
//*            AFEE CASH MOVEMENTS WCL.CSH.JFEEPAPR.MOVES(+1),         *
//*            LEDGER WCL.FEE.ACCTFEE.KSDS                             *
//* SCHEDULE : DAILY 06:39 ET, AFTER FEEIRAF AND BEFORE THE CASH      *
//*            POSTINGS OF THE DAY.                                    *
//* RESTART  : FROM THE TOP (CHARGED FEES ARE NOT REPEATED).           *
//*--------------------------------------------------------------------*
//PAPR     EXEC PFEEPAPR
