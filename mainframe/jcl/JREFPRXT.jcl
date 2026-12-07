//JREFPRXT JOB (WCL),'REF PRICE EXTRACT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JREFPRXT - DAILY PRICE EXTRACT (REFB2600) FOR THE REPORTING PORTAL *
//*            AND THE PRICE-AS-OF SERVICE (REF_PRICE TABLE, REFSP012) *
//* SCHEDULE : DAILY 18:00 ET AFTER JREFPRCL (RUNS ON NO-PRICE DAYS:   *
//*            HEADER / TRAILER ONLY).                                 *
//* RESTART  : FROM THE TOP (THE UPSERT IS IDEMPOTENT).                *
//* BACKUP   : JREFZPXT (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//PRXT     EXEC PREFPRXT
