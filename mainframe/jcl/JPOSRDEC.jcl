//JPOSRDEC JOB (WCL),'POS DAILY DECISION RPT',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JPOSRDEC - DAILY POSITION / TAX-LOT DECISION REPORT (POSR8200):    *
//*            LOT RELIEF DECISIONS (METHOD, TERM, GAIN, WASH),        *
//*            CANCELS UNDONE, POSITION BREAKS, EVERY POS REJECT.      *
//* SCHEDULE : DAILY 22:28 ET AFTER THE EOD CLOSE (JRECLIFE).          *
//* RESTART  : FROM THE TOP (READ-ONLY; A RERUN ADDS A GENERATION).    *
//* BACKUP   : JPOSZRDC (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RDEC     EXEC PPOSRDEC
