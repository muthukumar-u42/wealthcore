//PADVADJS PROC HLQ=WCL
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* PADVADJS - LAND     WCLAND OPTIONAL adjreq.yaml                    *
//*                           -> WCL.ADV.IN.ADJREQ(+1)                 *
//*            AJ010 ADVB1400 APPROVED PRODUCTION ADJUSTMENTS OF THE  *
//*                           BUSINESS DATE LOADED INTO               *
//*                           WCL.ADV.PROD.KSDS (SOURCE ADJS);        *
//*                           FRAMED, ALSO WCL.ADV.ADJSCUR             *
//*            AJ020 SORT     HEADER, RESULT, ADVISOR, ADJUSTMENT,    *
//*                           TRAILER (ADVSADJS)                       *
//*                           -> JADVADJS.ADJRES(+1)                   *
//*--------------------------------------------------------------------*
//LAND     EXEC PGM=WCLAND,PARM='OPTIONAL'
//YAMLIN   DD PATH='&INBOX/adjreq.yaml'
//LANDOUT  DD DSN=&HLQ..ADV.IN.ADJREQ(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=150)
//SYSOUT   DD SYSOUT=*
//AJ010    EXEC PGM=ADVB1400,COND=(4,LT,LAND)
//ADJIN    DD DSN=&HLQ..ADV.IN.ADJREQ(+1),DISP=SHR
//ADVMAST  DD DSN=&HLQ..ADV.ADVMAST.KSDS,DISP=SHR
//ADVPROD  DD DSN=&HLQ..ADV.PROD.KSDS,DISP=SHR
//AJRAW    DD DSN=&&AJRAW,DISP=(NEW,PASS),DCB=(RECFM=FB,LRECL=160)
//ADJSCUR  DD DSN=&HLQ..ADV.ADJSCUR,DISP=SHR
//BUSDT    DD DSN=&HLQ..REF.BUSDT,DISP=SHR
//RUNCTL   DD DSN=&HLQ..WC.RUNCTL.KSDS,DISP=SHR
//REJECTS  DD DSN=&HLQ..ADV.REJECTS(+1),DISP=(NEW,CATLG,DELETE),
//            DCB=(RECFM=FB,LRECL=400)
//AUDHIST  DD DSN=&HLQ..TRD.AUDHIST,DISP=MOD
//SYSOUT   DD SYSOUT=*
//AJ020    EXEC PGM=SORT,COND=(4,LT,AJ010)
//SORTIN   DD DSN=&&AJRAW,DISP=(OLD,DELETE)
//SORTOUT  DD DSN=&HLQ..ADV.JADVADJS.ADJRES(+1),
//            DISP=(NEW,CATLG,DELETE),DCB=(RECFM=FB,LRECL=160)
//SYSIN    DD DSN=&HLQ..SORT.CNTL(ADVSADJS),DISP=SHR
//SYSOUT   DD SYSOUT=*
