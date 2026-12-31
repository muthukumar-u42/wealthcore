//PCUSDTCL PROC HLQ=WCL
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* PCUSDTCL - DL010 CUSB2100 DTC POSITION STATEMENT LOAD             *
//*            OPTIONAL dtcstmt.dat -> WCL.CUS.DTCSTMT.KSDS           *
//*--------------------------------------------------------------------*
//DL010    EXEC PGM=CUSB2100
//DTCIN    DD PATH='&INBOX/dtcstmt.dat'
//DTCSTMT  DD DSN=&HLQ..CUS.DTCSTMT.KSDS,DISP=SHR
//BUSDT    DD DSN=&HLQ..REF.BUSDT,DISP=SHR
//RUNCTL   DD DSN=&HLQ..WC.RUNCTL.KSDS,DISP=SHR
//REJECTS  DD DSN=&HLQ..CUS.REJECTS(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=400)
//AUDHIST  DD DSN=&HLQ..TRD.AUDHIST,DISP=MOD
//SYSOUT   DD SYSOUT=*
