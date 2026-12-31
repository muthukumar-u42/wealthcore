//PADVREAT PROC HLQ=WCL
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* PADVREAT - RA010 ADVB1600 RE-ATTRIBUTION AFTER A RETROACTIVE      *
//*                           SPLIT CHANGE (ADV-BR-043).              *
//*                           OFFSETTING LEGS, SOURCE REAT, IN THE    *
//*                           CURRENT COMPENSATION PERIOD.            *
//*                           SKIPS RC 0 WHEN DATASRC IS UNSET.       *
//*--------------------------------------------------------------------*
//RA010    EXEC PGM=ADVB1600
//TRDMAST  DD DSN=&HLQ..TRD.TRDMAST.KSDS,DISP=SHR
//CLIACCT  DD DSN=&HLQ..CLI.ACCOUNT.KSDS,DISP=SHR
//ADVPROD  DD DSN=&HLQ..ADV.PROD.KSDS,DISP=SHR
//BUSDT    DD DSN=&HLQ..REF.BUSDT,DISP=SHR
//RUNCTL   DD DSN=&HLQ..WC.RUNCTL.KSDS,DISP=SHR
//REJECTS  DD DSN=&HLQ..ADV.REJECTS(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=400)
//AUDHIST  DD DSN=&HLQ..TRD.AUDHIST,DISP=MOD
//SYSOUT   DD SYSOUT=*
