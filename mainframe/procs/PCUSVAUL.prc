//PCUSVAUL PROC HLQ=WCL
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* PCUSVAUL - VL010 CUSB2400 VAULT INVENTORY                         *
//*            OPTIONAL vault.dat -> WCL.CUS.VAULT.KSDS               *
//*--------------------------------------------------------------------*
//VL010    EXEC PGM=CUSB2400
//VAULTIN  DD PATH='&INBOX/vault.dat'
//VAULT    DD DSN=&HLQ..CUS.VAULT.KSDS,DISP=SHR
//CUSLOCN  DD DSN=&HLQ..CUS.LOCATION.KSDS,DISP=SHR
//BUSDT    DD DSN=&HLQ..REF.BUSDT,DISP=SHR
//RUNCTL   DD DSN=&HLQ..WC.RUNCTL.KSDS,DISP=SHR
//REJECTS  DD DSN=&HLQ..CUS.REJECTS(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=400)
//AUDHIST  DD DSN=&HLQ..TRD.AUDHIST,DISP=MOD
//SYSOUT   DD SYSOUT=*
