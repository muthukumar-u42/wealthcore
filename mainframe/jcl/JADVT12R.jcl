//JADVT12R JOB (WCL),'ADV T12 ROLL',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVT12R - T12 ROLL (ADVB1500, ADV-BR-013) ON THE FIRST BUSINESS   *
//*            DAY OF THE MONTH -> WCL.ADV.ADVMAST.KSDS,               *
//*            WCL.ADV.JADVT12R.T12ROLL(+1)                            *
//* SCHEDULE : DAILY 19:34 ET, AFTER JADVADJS; ROLLS ONLY ON THE        *
//*            AFTER THE PRODUCTION ADJUSTMENTS (JADVADJS).            *
//* RESTART  : FROM THE TOP (AN AS-OF ALREADY AT THE PRIOR MONTH IS    *
//*            NOT ROLLED AGAIN).                                      *
//*--------------------------------------------------------------------*
//T12R     EXEC PADVT12R
