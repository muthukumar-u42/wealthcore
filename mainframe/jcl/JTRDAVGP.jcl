//JTRDAVGP JOB (WCL),'TRADE BOOKING',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JTRDAVGP - AVERAGE PRICE, CHARGES, SPLITS AND BOOKING.             *
//* SCHEDULE : CA-7 AFTER JTRDEXLD (RC <= 4).                          *
//* RESTART  : RESTARTABLE AT ANY STEP. TRDB2300/TRDB2500 COMMIT EVERY *
//*            WC_COMMIT_FREQ (DEFAULT 500) TRADES AND RESUME AFTER THE *
//*            LAST COMMITTED KEY (WCRUNCTL). GS-30 INJECTS AN ABEND   *
//*            WITH WC_ABEND_PGM/WC_ABEND_AT_COMMIT.                    *
//* RC       : 0 OK, 4 BUSINESS EXCEPTIONS, 8+ CONTROL FAILURE.        *
//*--------------------------------------------------------------------*
//BOOK     EXEC PTRDAVGP
