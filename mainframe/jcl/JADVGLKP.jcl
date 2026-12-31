//JADVGLKP JOB (WCL),'ADV GRID LOOKUP',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVGLKP - PAYOUT GRID LOOKUP (ADVU3100): GRID RATE FOR EACH       *
//*            ADVISOR FROM T12 AT THE START OF THE MONTH              *
//*            -> WCL.ADV.JADVGLKP.GRIDLOOK(+1)                        *
//* SCHEDULE : DAILY 20:10 ET, AFTER THE ADVISOR RECEIVABLE (JADVRECV).*
//* RESTART  : FROM THE TOP (NO MASTER IS UPDATED).                    *
//*--------------------------------------------------------------------*
//GLKP     EXEC PADVGLKP
