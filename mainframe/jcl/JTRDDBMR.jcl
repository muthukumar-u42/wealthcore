//JTRDDBMR JOB (WCL),'TRD DB2 MIRROR',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JTRDDBMR - BOOKED TRADE DB2 MIRROR (TRDB2900): EVERY FILLED TRADE  *
//*            ON TRDMAST UPSERTED TO WCL_TRD.TRD_TRADE WITH ITS       *
//*            CHARGE ROWS (TRD_CHARGE) FOR THE TRD STORED PROCEDURES; *
//*            CONTROL REPORT BY STATUS AND THE SYNC OUTCOME.          *
//* SCHEDULE : DAILY 22:01 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (THE UPSERT IS IDEMPOTENT; A SQL ERROR     *
//*            ROLLS THE WHOLE SYNC BACK, RC 8).                       *
//* BACKUP   : JTRDZDBM (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//DBMR     EXEC PTRDDBMR
