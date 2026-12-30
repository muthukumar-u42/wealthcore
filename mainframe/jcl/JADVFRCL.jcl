//JADVFRCL JOB (WCL),'ADV FEE REFUND CLAW',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JADVFRCL - FEE-REFUND CLAWBACK (ADVB4300): EACH TERMINATION FEE    *
//*            REFUND CREDITED TODAY, ONE CLAWBACK LEG PER ORIGINAL    *
//*            FEE PRODUCTION LEG -> WCL.ADV.PROD.KSDS,                *
//*            WCL.ADV.JADVFRCL.FRCLAW(+1)                             *
//* SCHEDULE : DAILY 19:35 ET, AFTER THE T12 ROLL (JADVT12R).          *
//* RESTART  : FROM THE TOP (KEYS ALREADY LOADED ARE SKIPPED).         *
//*--------------------------------------------------------------------*
//FRCL     EXEC PADVFRCL
