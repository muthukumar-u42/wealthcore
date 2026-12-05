//JTRDEXLD JOB (WCL),'EXEC LOAD',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JTRDEXLD - LOAD AND VALIDATE THE DAY'S VENUE EXECUTIONS.           *
//* SCHEDULE : CA-7 16:20 AFTER THE MARKET CLOSE DROP COPY (TRIGGER    *
//*            ON WCL.TRD.IN.EXEC ARRIVAL), BEFORE JTRDAVGP.           *
//* RESTART  : FROM THE TOP (LAND CREATES A NEW GENERATION).           *
//* RC       : 0 OK, 4 BUSINESS REJECTS, 8+ CONTROL FAILURE / ALERT.   *
//*--------------------------------------------------------------------*
//EXECLOAD EXEC PTRDEXLD
