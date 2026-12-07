//JPOSRTRN JOB (WCL),'POS DAILY LOT ACTIVITY',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JPOSRTRN - DAILY POSITION / TAX-LOT TRANSACTION REPORT (POSR8100): *
//*            LOTS OPENED, RELIEVED AND REINSTATED TODAY WITH BASIS,  *
//*            GAINS AND WASH; POSITIONS WITH ACTIVITY; TOTALS.        *
//* SCHEDULE : DAILY 22:26 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JPOSZRTN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RTRN     EXEC PPOSRTRN
