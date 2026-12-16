//JCLIACXT JOB (WCL),'CLI ACCOUNT EXTRACT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCLIACXT - ACCOUNT EXTRACT -> WCL.CLI.JCLIACXT.ACCTOUT(+1)         *
//*            (CONSUMED BY ORD, FEE, RPT, RSK, JAVA)                  *
//* SCHEDULE : CLI-DAILY AFTER CLITAXD, CLICLOS AND CLIASYN (FINAL     *
//*            WITHHOLDING FLAGS, CLOSURES AND SYNCED ACCOUNTS)        *
//* RESTART  : FROM THE TOP (READ ONLY ON THE MASTERS)                 *
//*--------------------------------------------------------------------*
//ACXT     EXEC PCLIACXT
