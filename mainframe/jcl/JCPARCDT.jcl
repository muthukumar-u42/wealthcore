//JCPARCDT JOB (WCL),'CPA RECORD DATE SNAP',CLASS=A,MSGCLASS=X
//*--------------------------------------------------------------------*
//* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. APACHE-2.0  *
//* JCPARCDT - RECORD-DATE HOLDER SNAPSHOT (CPAB1600): HOLDERS OF      *
//*            RECORD = SETTLED POSITION AT EOD OF THE RECORD DATE     *
//*            (CPA-BR-010/012), ONLY FOR CONFIRMED EVENTS.            *
//* SCHEDULE : CPA-EOD 19:10 ET AFTER JPOSSDRL (TODAY'S JSTLSETL       *
//*            SETTLEMENTS ROLLED INTO THE SETTLED POSITION).          *
//* RESTART  : FROM THE TOP (EXISTING SNAPSHOT ROWS ARE KEPT).         *
//* BACKUP   : JCPAZHSN (BACKUP-DAILY).                                *
//*--------------------------------------------------------------------*
//RCDT     EXEC PCPARCDT
