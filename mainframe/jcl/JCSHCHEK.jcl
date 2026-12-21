//JCSHCHEK JOB (WCL),'CSH CHECK ISSUE',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHCHEK - CHECK ISSUE (CSHB5300, CS08 REQUESTS)                   *
//*            -> WCL.CSH.JCSHCHEK.CHKREG(+1) CHECK REGISTER           *
//*            -> WCL.CSH.JCSHCHEK.MOVES(+1)  CHKD MOVEMENTS           *
//* SCHEDULE : CSH-EOD WHEN checks.yaml IS LANDED, BEFORE JCSHSWEP     *
//* RESTART  : FROM THE TOP (LOGGED REQUEST IDS ARE SKIPPED).          *
//*            RC 4 = AT LEAST ONE REQUEST REJECTED (SEE REJECTS).     *
//*--------------------------------------------------------------------*
//CHEK     EXEC PCSHCHEK
