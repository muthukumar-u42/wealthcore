//JCLIZBEN JOB (WCL),'CLI BACKUP BENEF',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCLIZBEN - DAILY BACKUP OF WCL.CLI.BENEF.KSDS                   **
//*            WITH WEEKLY/MONTHLY/YEARLY PROMOTION (07 SECTION 5).   *
//* SCHEDULE : BACKUP-DAILY STREAM, AFTER ALL EOD STREAMS, BEFORE     *
//*            THE DATE ROLL (JREFCALR).                              *
//* RESTART  : FROM THE TOP; (+1) IS CATALOGUED ONLY ON RC <= 4.       *
//* RESTORE  : DELETE/DEFINE THE CLUSTER, REPRO FROM THE CHOSEN        *
//*            GENERATION, CHECK AGAINST WCL.WC.BKCTL.KSDS (BO-BK-03). *
//*--------------------------------------------------------------------*
//BKUP     EXEC PCLIZBEN
