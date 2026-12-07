//JCLIRTRN JOB (WCL),'CLI DAILY TRANS RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCLIRTRN - DAILY CLIENT / ACCOUNT TRANSACTION REPORT (CLIR8100):   *
//*            CLIENTS CREATED / MAINTAINED, ACCOUNTS OPENED / STATUS  *
//*            CHANGES WITH RESTRICTIONS, TOTALS BY STATUS.            *
//* SCHEDULE : DAILY 22:04 ET AFTER CLI-DAILY (JCLIASYN).              *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCLIZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PCLIRTRN
