//JFEEPROD JOB (WCL),'FEE PRODUCTION ADV',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEPROD - FEE-BASED PRODUCTION CREDIT TO ADV (FEEB7100) OF THE    *
//*            ADVISORY FEES COLLECTED TODAY, ONE RECORD PER ADVISOR   *
//*            SPLIT LEG -> WCL.FEE.JFEEPROD.FEEPROD(+1)               *
//* SCHEDULE : DAILY 06:40 ET, AFTER THE PAPER STATEMENT FEE AND THE   *
//*            FEE COLLECTION / PAYING ACCOUNT RUNS; BEFORE THE ADV    *
//*            PRODUCTION LOAD (JADVPRDL).                             *
//* RESTART  : FROM THE TOP (READ-ONLY ON THE COLLECTION RESULTS).     *
//*--------------------------------------------------------------------*
//PROD     EXEC PFEEPROD
