//JADVPAYC JOB (WCL),'ADV MONTHLY PAYOUT CALC',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVPAYC - MONTHLY ADVISOR PAYOUT (ADVR7200 + ADVU3200): START-    *
//*            RATE LEGS, TIER-CROSSING UPLIFT, GUARANTEE TOP-UP,      *
//*            DEFERRAL, RECEIVABLE, PAY DATE, STATEMENTS (PAYRPT);    *
//*            THEN ADVB5300 SUNSET SPLIT (ADV-BR-052).                *
//* SCHEDULE : DAILY 20:05 ET; THE PROGRAM ACTS ONLY ON BD+3 OF THE    *
//*            MONTH (PARM='FORCE' FOR AN OFF-CYCLE RERUN).            *
//* RESTART  : FROM THE TOP (ADVISORS WITH A PAYOUT RECORD ARE NOT     *
//*            PAID AGAIN). RC 8 = ADVISOR HELD (SEE REJECTS).         *
//*--------------------------------------------------------------------*
//PAYC     EXEC PADVPAYC
