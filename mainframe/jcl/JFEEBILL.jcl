//JFEEBILL JOB (WCL),'ADVISORY BILLING RUN',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JFEEBILL - QUARTERLY ADVISORY BILLING IN ADVANCE (FEEB2300):       *
//*            HOUSEHOLD TIERS, NEW-ACCOUNT PRORATION, $250 MINIMUM,   *
//*            2.50% CAP, PRO-RATA ALLOCATION, INVOICES (FEE-BR-010..  *
//*            013, 020/021, 030).                                     *
//* SCHEDULE : BD+2 OF THE QUARTER 18:30 ET WHEN billaum.yaml (PRT     *
//*            QUARTER-END AUM) IS LANDED.                             *
//* RESTART  : FROM THE TOP (ISSUED INVOICES ARE NOT RE-ISSUED).       *
//*            RC 4 = REJECTED ACCOUNTS OR HOUSEHOLDS (SEE REJECTS).   *
//*--------------------------------------------------------------------*
//BILL     EXEC PFEEBILL
