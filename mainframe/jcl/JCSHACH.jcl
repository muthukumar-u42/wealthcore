//JCSHACH  JOB (WCL),'ACH BATCH',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHACH  - ACH BATCH (CSHB5200, CSH-BR-033): DEPOSITS/WITHDRAWALS  *
//*            WITH THE 14:00 SAME-DAY CUT-OFF, RDFI RETURNS (10-DAY   *
//*            DEPOSIT HOLD), NACHA FILE TO THE ODFI.                  *
//* SCHEDULE : CSH-EOD 20:05 ET WHEN ach.yaml IS LANDED, BEFORE THE    *
//*            JOURNALS AND THE SWEEP.                                 *
//* RESTART  : FROM THE TOP (LEDGER REQUEST IDS ARE SKIPPED).          *
//*            RC 4 = AT LEAST ONE RECORD REJECTED (SEE REJECTS).      *
//*--------------------------------------------------------------------*
//ACH      EXEC PCSHACH
