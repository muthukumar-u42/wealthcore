//JCLIRDEC JOB (WCL),'CLI DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCLIRDEC - DAILY ONBOARDING / KYC / AML DECISION REPORT (CLIR8200):*
//*            CIP DECISIONS, WATCH / EDD COMPLIANCE DECISIONS, ALERTS *
//*            AND WORKLIST ITEMS WITH THE ACTION TAKEN, CLI REJECTS.  *
//* SCHEDULE : DAILY 22:06 ET AFTER CLI-DAILY (JCLIASYN).              *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JCLIZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PCLIRDEC
