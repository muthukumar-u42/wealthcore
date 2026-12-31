//JADVZBNS JOB (WCL),'ADV BACKUP BONUS',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVZBNS - DAILY BACKUP OF REPORT WCL.ADV.JADVBONS.BONUS           *
//*            WITH WEEKLY/MONTHLY/YEARLY PROMOTION (07 SECTION 5).   *
//* SCHEDULE : BACKUP-DAILY STREAM, AFTER ADVBONS  (THE REPORT JOB),   *
//*            BEFORE THE DATE ROLL (JREFCALR).                       *
//* RESTART  : FROM THE TOP; (+1) IS CATALOGUED ONLY ON RC <= 4.       *
//* RESTORE  : REPRO THE CHOSEN ARCHIVE GENERATION TO A NEW REPORT     *
//*            GENERATION; CHECK AGAINST WCL.WC.BKCTL.KSDS (BO-BK-03). *
//*--------------------------------------------------------------------*
//BKUP     EXEC PADVZBNS
