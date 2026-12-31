//PADVGLKP PROC HLQ=WCL
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* PADVGLKP - GL010 ADVU3100 GRID RATE BY ADVISOR FROM T12 AND THE   *
//*                           ADVISOR GRID; FRAMED, ALSO               *
//*                           WCL.ADV.GLKPCUR                          *
//*            GL020 SORT     HEADER, RESULT, ADVISOR, TRAILER         *
//*                           (ADVSGLKP)                               *
//*                           -> JADVGLKP.GRIDLOOK(+1)                 *
//*--------------------------------------------------------------------*
//GL010    EXEC PGM=ADVU3100
//ADVMAST  DD DSN=&HLQ..ADV.ADVMAST.KSDS,DISP=SHR
//ADVGRID  DD DSN=&HLQ..ADV.GRID.KSDS,DISP=SHR
//GLRAW    DD DSN=&&GLRAW,DISP=(NEW,PASS),DCB=(RECFM=FB,LRECL=150)
//GLKPCUR  DD DSN=&HLQ..ADV.GLKPCUR,DISP=SHR
//BUSDT    DD DSN=&HLQ..REF.BUSDT,DISP=SHR
//RUNCTL   DD DSN=&HLQ..WC.RUNCTL.KSDS,DISP=SHR
//REJECTS  DD DSN=&HLQ..ADV.REJECTS(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=400)
//AUDHIST  DD DSN=&HLQ..TRD.AUDHIST,DISP=MOD
//SYSOUT   DD SYSOUT=*
//GL020    EXEC PGM=SORT,COND=(4,LT,GL010)
//SORTIN   DD DSN=&&GLRAW,DISP=(OLD,DELETE)
//SORTOUT  DD DSN=&HLQ..ADV.JADVGLKP.GRIDLOOK(+1),
//            DISP=(NEW,CATLG,DELETE),DCB=(RECFM=FB,LRECL=150)
//SYSIN    DD DSN=&HLQ..SORT.CNTL(ADVSGLKP),DISP=SHR
//SYSOUT   DD SYSOUT=*
