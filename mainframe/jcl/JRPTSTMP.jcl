//JRPTSTMP JOB (WCL),'RPT STATEMENTS',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JRPTSTMP - MONTHLY / QUARTERLY CLIENT STATEMENT PRINT STREAM       *
//*            (RPTR1800). MONTHLY FOR ACCOUNTS WITH ACTIVITY,         *
//*            QUARTERLY FOR EVERY ACCOUNT WITH A POSITION OR BALANCE  *
//*            (RPT-BR-001). OUT-OF-BALANCE STATEMENTS ARE SUPPRESSED  *
//*            (RPT-BR-002). EVERY STATEMENT IS INDEXED WITH ITS       *
//*            RETENTION CLASS (RPT-BR-061).                           *
//* SCHEDULE : BD+1 AFTER MONTH END, ON REQUEST.                       *
//* PARM     : SPARM=[M|Q][YYYYMM][,ACCOUNTnn][,REPRINT]               *
//* RESTART  : FROM THE TOP (INDEXED STATEMENTS ARE NOT REPEATED).     *
//*--------------------------------------------------------------------*
//STMP     EXEC PRPTSTMP,SPARM=&SPARM
