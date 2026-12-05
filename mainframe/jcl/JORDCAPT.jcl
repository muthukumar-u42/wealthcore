//JORDCAPT JOB (WCL),'ORDER CAPTURE',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JORDCAPT - BATCH ORDER CAPTURE: LAND FEED, VALIDATE, ROUTE.        *
//* SCHEDULE : CA-7 INTRADAY WINDOW (09:30) AFTER JREFSOD.             *
//* RESTART  : FROM OR010 IF LAND COMPLETED (TRDMAST WRITES ARE        *
//*            KEYED; A RERUN REJECTS DUPLICATES WITH ORD-BR-051).     *
//* RC       : 0 OK, 4 BUSINESS REJECTS, 8+ CONTROL FAILURE.           *
//*--------------------------------------------------------------------*
//CAPTURE  EXEC PORDCAPT
