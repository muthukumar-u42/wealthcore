//JCUSLOCP JOB (WCL),'CUS LOCATION POSTING',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCUSLOCP - CUSTODY LOCATION POSTING (CUSB1100): EVERY SETTLED      *
//*            TRADE MOVES SHARES BETWEEN THE STREET AND THE CUSTOMER  *
//*            LOCATION AS A DOUBLE-ENTRY MOVEMENT (CUS-BR-002).       *
//* SCHEDULE : PREOPEN 06:44 ET AFTER JSTLSETL.                        *
//* RESTART  : FROM THE TOP (THE LOCMOVE JOURNAL SKIPS POSTED TRADES). *
//* BACKUP   : JCUSZMOV (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//LOCP     EXEC PCUSLOCP
