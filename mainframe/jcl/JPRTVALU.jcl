//JPRTVALU JOB (WCL),'PRT DAILY VALUATION',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JPRTVALU - DAILY VALUATION (PRTB1100): EVERY POSITION AT THE REF   *
//*            APPROVED PRICE (HELD / FAIR-VALUE FLAGS), BOND AI,      *
//*            ACCOUNT VALUE, TODAY'S EXTERNAL FLOWS FROM CSH MOVES.   *
//* SCHEDULE : PRT-EOD 21:30 ET AFTER JREFPRCL, JPOSSDRL AND THE CSH   *
//*            EOD CHAIN (JCSHACCR).                                   *
//* RESTART  : FROM THE TOP (TODAY'S ROWS ARE REWRITTEN).              *
//* BACKUP   : JPRTZVAL / JPRTZAVL (BACKUP-DAILY).                     *
//*--------------------------------------------------------------------*
//VALU     EXEC PPRTVALU
