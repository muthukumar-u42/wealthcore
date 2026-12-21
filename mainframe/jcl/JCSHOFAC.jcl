//JCSHOFAC JOB (WCL),'CSH BENEFICIARY OFAC',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCSHOFAC - OFAC RE-SCREEN OF BENEFICIARIES (CSHB5600)              *
//*            -> WCL.CSH.JCSHOFAC.OFACRES(+1) RESULT PER BENEFICIARY  *
//*            -> WCL.CLI.BENEF.KSDS MIRROR WITH LAST SCREEN RESULT    *
//* SCHEDULE : DAILY AFTER CLI-DAILY (WATCH LIST SCREEN, ACCOUNT SYNC)*
//*            BEFORE THE CSH DAILY REPORTS.                           *
//* RESTART  : FROM THE TOP (A HIT KEEPS ITS FIRST HIT DATE).          *
//*            RC 4 = AT LEAST ONE NEW HIT OR REJECT (SEE REJECTS).    *
//*--------------------------------------------------------------------*
//OFAC     EXEC PCSHOFAC
